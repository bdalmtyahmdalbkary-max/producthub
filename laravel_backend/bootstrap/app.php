<?php

use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware) {
        // The mobile client authenticates with Bearer tokens, so the api
        // group needs no cookie/session middleware. Rate limiting is set
        // per route with `throttle:...` in routes/api.php.
    })
    ->withExceptions(function (Exceptions $exceptions) {
        // Always answer /api/* with JSON, even without an Accept header.
        $exceptions->shouldRenderJsonWhen(function ($request, $e) {
            return $request->is('api/*') || $request->expectsJson();
        });
    })->create();