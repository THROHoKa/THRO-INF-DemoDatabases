FROM mcr.microsoft.com/dotnet/sdk:8.0-bookworm-slim AS build-validator
WORKDIR /src
COPY validator/SlideSqlValidator.csproj ./
RUN dotnet restore
COPY validator/Program.cs ./
RUN dotnet publish --configuration Release --no-restore --output /out

FROM mcr.microsoft.com/dotnet/runtime:8.0-bookworm-slim AS dotnet-runtime

FROM node:24-bookworm-slim
COPY --from=dotnet-runtime /usr/share/dotnet /usr/share/dotnet
RUN ln -s /usr/share/dotnet/dotnet /usr/local/bin/dotnet
ENV DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1
COPY --from=build-validator /out /app/validator
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts
COPY server.cjs questions.cjs extra-questions.cjs slide-sql.cjs ./
COPY public ./public
USER node
EXPOSE 8080
CMD ["node", "server.cjs"]
