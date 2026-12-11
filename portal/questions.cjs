'use strict';

const schemas = {
  Students: {
    Students: ['Matriculation · PK', 'Name', 'Birthday'],
    Lecturers: ['Name · PK', 'Office', 'Tel'],
    Events: ['Name + Semester · PK', 'Room', 'Lecturer → Lecturers.Name'],
    Student_in_Event: ['id · PK', 'Student → Students.Matriculation', 'Event + Semester → Events', 'Grade · nullable']
  },
  BikeStore: {
    categories: ['category_id · PK', 'category_name'],
    brands: ['brand_id · PK', 'brand_name'],
    products: ['product_id · PK', 'product_name', 'brand_id → brands', 'category_id → categories', 'model_year', 'list_price'],
    customers: ['customer_id · PK', 'first_name', 'last_name', 'phone', 'email', 'street', 'city', 'state', 'zip_code'],
    orders: ['order_id · PK', 'customer_id → customers', 'order_status', 'order_date', 'required_date', 'shipped_date', 'store_id → stores', 'staff_id → staffs'],
    order_items: ['order_id + item_id · PK', 'order_id → orders', 'product_id → products', 'quantity', 'list_price', 'discount'],
    staffs: ['staff_id · PK', 'store_id → stores', 'manager_id → staffs', 'first_name', 'last_name', 'email', 'phone', 'active'],
    stores: ['store_id · PK', 'store_name', 'city', 'state', 'street', 'zip_code', 'phone', 'email']
  }
};

function question(kind, task, prefix, answer, suffix = '', tables) {
  return { kind, task, prefix, answer, suffix, tables };
}

const quizzes = {
  students: {
    database: 'Students',
    title: 'Query fundamentals',
    summary: 'Complete SELECT, FROM, and WHERE fragments.',
    questions: [
      question('SELECT', 'Return the name and birthday of each student, in that column order.',
        'SELECT ', 'Name, Birthday', '\nFROM dbo.Students;'),
      question('FROM', 'Select the table that contains lecturer names and offices.',
        'SELECT Name, Office\nFROM ', 'dbo.Lecturers', ';'),
      question('WHERE', 'Keep students whose matriculation number is 4040 or higher.',
        'SELECT Matriculation, Name\nFROM dbo.Students\nWHERE ', 'Matriculation >= 4040', ';'),
      question('SELECT', 'Return the lecture name, semester, and room, in that column order.',
        'SELECT ', 'Name, Semester, Room', '\nFROM dbo.Events;'),
      question('WHERE', 'Keep enrollments with a grade that has not been recorded.',
        'SELECT Student, Event, Semester\nFROM dbo.Student_in_Event\nWHERE ', 'Grade IS NULL', ';'),
      question('FROM', 'Select the table that records lecture names and terms.',
        'SELECT Name, Semester\nFROM ', 'dbo.Events', ';'),
      question('SELECT', 'Count the recorded grades. Leave enrollments without a grade out of the count.',
        'SELECT ', 'COUNT(Grade)', '\nFROM dbo.Student_in_Event;'),
      question('WHERE', 'In semester ws25, keep enrollments whose grade is 2.0 or better.',
        'SELECT Student, Event, Grade\nFROM dbo.Student_in_Event\nWHERE ', "Semester = 'ws25' AND Grade <= 2.0", ';'),
      question('WHERE', 'List lecturers whose office number begins with A21.',
        'SELECT Name, Office\nFROM dbo.Lecturers\nWHERE ', "Office LIKE 'A21%'", ';'),
      question('FROM', 'Join students (s) to their enrollments (b) using the student identifier.',
        'SELECT s.Name, b.Event, b.Semester\nFROM ',
        'dbo.Students AS s INNER JOIN dbo.Student_in_Event AS b ON s.Matriculation = b.Student', ';')
    ]
  },
  'bike-left-joins': {
    database: 'BikeStore',
    title: 'LEFT JOINs',
    summary: 'Keep bikes and customers even when related rows are missing.',
    questions: [
      question('FROM', 'Use products (p) as the preserved table and join its order lines (i). Keep products without order lines.',
        'SELECT p.product_name, i.order_id\nFROM ',
        'dbo.products AS p LEFT JOIN dbo.order_items AS i ON p.product_id = i.product_id', ';',
        ['products', 'order_items']),
      question('ON', 'Connect each product to its order lines using the shared key.',
        'SELECT p.product_name, i.quantity\nFROM dbo.products AS p\nLEFT JOIN dbo.order_items AS i ON ',
        'p.product_id = i.product_id', ';', ['products', 'order_items']),
      question('WHERE', 'Keep products that did not match a single order line.',
        'SELECT p.product_name\nFROM dbo.products AS p\nLEFT JOIN dbo.order_items AS i ON p.product_id = i.product_id\nWHERE ',
        'i.order_id IS NULL', ';', ['products', 'order_items']),
      question('ON', 'Keep all customers and match only their pending orders, which have status 1.',
        'SELECT c.last_name, o.order_id\nFROM dbo.customers AS c\nLEFT JOIN dbo.orders AS o ON ',
        'c.customer_id = o.customer_id AND o.order_status = 1', ';', ['customers', 'orders']),
      question('SELECT', 'Show the product name and count of matching order lines. A product with no match must get zero.',
        'SELECT ', 'p.product_name, COUNT(i.order_id)',
        '\nFROM dbo.products AS p\nLEFT JOIN dbo.order_items AS i ON i.product_id = p.product_id\nGROUP BY p.product_id, p.product_name;', ['products', 'order_items'])
    ]
  },
  'bike-aggregates': {
    database: 'BikeStore',
    title: 'Aggregate functions',
    summary: 'Count rows, average prices, and total sales across joins.',
    questions: [
      question('SELECT', 'Return a single count of all orders.', 'SELECT ', 'COUNT(order_id)', '\nFROM dbo.orders;', ['orders']),
      question('SELECT', 'Calculate the mean list price across all products.',
        'SELECT ', 'AVG(list_price)', '\nFROM dbo.products;', ['products']),
      question('SELECT', 'Return the total quantity ordered across all order lines.',
        'SELECT ', 'SUM(quantity)', '\nFROM dbo.order_items;', ['order_items']),
      question('FROM', 'Join order lines (i) to orders (o) so the fixed filter can restrict the sum to completed orders.',
        'SELECT SUM(i.quantity)\nFROM ',
        'dbo.order_items AS i INNER JOIN dbo.orders AS o ON o.order_id = i.order_id',
        '\nWHERE o.order_status = 4;', ['order_items', 'orders']),
      question('SELECT', 'Sum the discounted line values. Each line is quantity × list price × (1 − discount).',
        'SELECT ', 'SUM(quantity * list_price * (1 - discount))', '\nFROM dbo.order_items;', ['order_items'])
    ]
  },
  'bike-grouping': {
    database: 'BikeStore',
    title: 'Grouping',
    summary: 'Choose grouping keys and filter groups after aggregation.',
    questions: [
      question('GROUP BY', 'Produce one average list price per model year.',
        'SELECT model_year, AVG(list_price)\nFROM dbo.products\nGROUP BY ', 'model_year', ';', ['products']),
      question('GROUP BY', 'Count orders separately for each status code.',
        'SELECT order_status, COUNT(order_id)\nFROM dbo.orders\nGROUP BY ', 'order_status', ';', ['orders']),
      question('GROUP BY', 'Return one count for each combination of store and order status.',
        'SELECT store_id, order_status, COUNT(order_id)\nFROM dbo.orders\nGROUP BY ', 'store_id, order_status', ';', ['orders']),
      question('GROUP BY', 'Return one count per brand. Keep brands separate even if their names match.',
        'SELECT b.brand_name, COUNT(p.product_id)\nFROM dbo.brands AS b\nINNER JOIN dbo.products AS p ON p.brand_id = b.brand_id\nGROUP BY ',
        'b.brand_id, b.brand_name', ';', ['brands', 'products']),
      question('HAVING', 'Keep customers who placed at least two orders.',
        'SELECT customer_id, COUNT(order_id)\nFROM dbo.orders\nGROUP BY customer_id\nHAVING ', 'COUNT(order_id) >= 2', ';', ['orders'])
    ]
  }
};

module.exports = { quizzes, schemas };
