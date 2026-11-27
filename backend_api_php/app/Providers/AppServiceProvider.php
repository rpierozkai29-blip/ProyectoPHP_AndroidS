<?php

namespace App\Providers;

use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // Login: 5 intentos por minuto por combinación IP + usuario (evita fuerza bruta)
        RateLimiter::for('login', function (Request $request) {
            return Limit::perMinute(5)
                ->by(mb_strtolower((string) $request->input('usuario')).'|'.$request->ip())
                ->response(fn () => response()->json([
                    'message' => 'Demasiados intentos. Espera un minuto e inténtalo de nuevo.',
                ], 429));
        });

        // API autenticada: la app pide varios reportes en paralelo por pantalla
        RateLimiter::for('api', function (Request $request) {
            return Limit::perMinute(240)->by($request->user()?->id ?: $request->ip());
        });
    }
}
