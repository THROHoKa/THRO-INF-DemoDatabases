using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using Microsoft.SqlServer.TransactSql.ScriptDom;

var dataset = args.Length == 0 ? "zoo" : args[0];
return SlideSelect.IsAllowed(Console.In.ReadToEnd(), dataset) ? 0 : 2;

static class SlideSelect
{
    private static readonly HashSet<string> ZooTables = new(StringComparer.OrdinalIgnoreCase)
    {
        "Animal", "Relishes"
    };

    private static readonly HashSet<string> AdvancedTables = new(StringComparer.OrdinalIgnoreCase)
    {
        "products"
    };

    private static readonly HashSet<string> AbcTables = new(StringComparer.OrdinalIgnoreCase)
    {
        "customers", "orders", "order_items"
    };

    private static readonly HashSet<string> AdvancedFunctions = new(StringComparer.OrdinalIgnoreCase)
    {
        "getAge"
    };

    private static readonly HashSet<string> AbcFunctions = new(StringComparer.OrdinalIgnoreCase)
    {
        "getCustomerSales", "getABCLevel", "getCumulativeSales", "getCustomerClassification"
    };

    private static readonly HashSet<string> Functions = new(StringComparer.OrdinalIgnoreCase)
    {
        "ABS", "AVG", "CEILING", "CHARINDEX", "CONCAT", "COUNT", "COUNT_BIG", "DATEADD", "DATEDIFF",
        "DAY", "FLOOR", "LEN", "LOWER", "LTRIM", "MAX", "MIN", "MONTH", "REPLACE", "ROUND", "RTRIM",
        "SUBSTRING", "SUM", "TRIM", "UPPER", "YEAR"
    };

    private static readonly HashSet<string> ReadOnlyReferences = new(StringComparer.Ordinal)
    {
        "QualifiedJoin", "UnqualifiedJoin", "JoinParenthesisTableReference", "QueryDerivedTable", "InlineDerivedTable"
    };

    public static bool IsAllowed(string sql, string dataset)
    {
        if (dataset is not ("zoo" or "advanced-sql" or "bikestore-abc")) return false;
        if (sql.Length is 0 or > 10000 || sql.Contains('\0')) return false;
        var parser = new TSql160Parser(initialQuotedIdentifiers: true);
        var tree = parser.Parse(new StringReader(sql), out var errors);
        if (errors.Count != 0 || tree is not TSqlScript script ||
            script.Batches.Count != 1 || script.Batches[0].Statements.Count != 1 ||
            script.Batches[0].Statements[0] is not SelectStatement select ||
            script.ScriptTokenStream.Any(token => token.TokenType == TSqlTokenType.Go))
        {
            return false;
        }

        return Check(select, dataset);
    }

    private static bool Check(TSqlFragment node, string dataset)
    {
        switch (node)
        {
            case SelectStatement select when select.Into != null || select.On != null ||
                select.OptimizerHints.Count != 0 || select.WithCtesAndXmlNamespaces != null:
            case QueryExpression query when query.ForClause != null:
            case SelectSetVariable or VariableReference or GlobalVariableExpression or
                NextValueForExpression or ParameterlessCall:
                return false;
            case NamedTableReference table:
                var name = table.SchemaObject;
                if (name.Identifiers.Count is < 1 or > 2 ||
                    (name.SchemaIdentifier != null && !name.SchemaIdentifier.Value.Equals("dbo", StringComparison.OrdinalIgnoreCase)) ||
                    !(dataset switch { "advanced-sql" => AdvancedTables, "bikestore-abc" => AbcTables, _ => ZooTables }).Contains(name.BaseIdentifier.Value) || table.TableHints.Count != 0)
                {
                    return false;
                }
                break;
            case TableReference reference when !ReadOnlyReferences.Contains(reference.GetType().Name):
                return false;
            case FunctionCall function when !AllowedFunction(function, dataset):
                return false;
        }

        // Walk AST children only. Token streams and source positions are not AST nodes.
        foreach (PropertyInfo property in node.GetType().GetProperties())
        {
            if (property.GetIndexParameters().Length != 0) continue;

            if (typeof(TSqlFragment).IsAssignableFrom(property.PropertyType))
            {
                if (property.GetValue(node) is TSqlFragment child && !Check(child, dataset)) return false;
            }
            else if (property.PropertyType.IsGenericType &&
                typeof(TSqlFragment).IsAssignableFrom(property.PropertyType.GetGenericArguments()[0]) &&
                property.GetValue(node) is IEnumerable children)
            {
                foreach (TSqlFragment child in children)
                {
                    if (!Check(child, dataset)) return false;
                }
            }
        }
        return true;
    }

    private static bool AllowedFunction(FunctionCall function, string dataset)
    {
        if (function.CallTarget == null) return Functions.Contains(function.FunctionName.Value);
        return dataset != "zoo" && function.CallTarget is MultiPartIdentifierCallTarget target &&
            target.MultiPartIdentifier.Identifiers.Count == 1 &&
            target.MultiPartIdentifier.Identifiers[0].Value.Equals("dbo", StringComparison.OrdinalIgnoreCase) &&
            (dataset == "bikestore-abc" ? AbcFunctions : AdvancedFunctions).Contains(function.FunctionName.Value);
    }

}
