// Data sources: the mock REST APIs server.mjs serves on :4500.
// app.spec and every surface that binds one @import this file; since
// Vector #4677 a source a file neither declares nor @imports does not compile.
// Keep the endpoints on 4500: src/api-origin.mjs reroutes them for another port.

source TasksAPI {
  endpoint: "http://localhost:4500/api/tasks"
  method: GET
  cache: 1
  retry: 3
}

source StatsAPI {
  endpoint: "http://localhost:4500/api/stats"
  method: GET
  cache: 1
}

source UsersAPI {
  endpoint: "http://localhost:4500/api/users"
  method: GET
  cache: 5
}

source ActivityAPI {
  endpoint: "http://localhost:4500/api/activity"
  method: GET
  cache: 2
}

source NotificationsAPI {
  endpoint: "http://localhost:4500/api/notifications"
  method: GET
  cache: 2
  retry: 2
}

source ProductsAPI {
  endpoint: "http://localhost:4500/api/products"
  method: GET
  cache: 5
}

source CategoriesAPI {
  endpoint: "http://localhost:4500/api/categories"
  method: GET
  cache: 10
}
