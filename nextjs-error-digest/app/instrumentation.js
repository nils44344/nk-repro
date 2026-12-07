// Next.js calls onRequestError for errors caught on the server (Server Components, Route Handlers, Server Actions).
export async function onRequestError(err, request, context) {
  console.log('[onRequestError] ' + JSON.stringify({
    message: err.message, digest: err.digest, path: request.path, method: request.method,
    routerKind: context.routerKind, routePath: context.routePath, routeType: context.routeType,
  }));
}
