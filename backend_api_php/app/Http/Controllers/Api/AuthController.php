<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    private const TOKEN_NAME = 'app_movil';

    public function login(Request $request): JsonResponse
    {
        $data = $request->validate([
            'usuario' => 'required|string|max:100',
            'password' => 'required|string|max:255',
        ]);

        $user = User::where('usuario', trim($data['usuario']))->first();

        if (! $user || ! $this->passwordValido($data['password'], (string) $user->password)) {
            return response()->json(['message' => 'Usuario o contraseña incorrectos.'], 401);
        }

        if (! $user->activo) {
            return response()->json(['message' => 'Tu usuario está desactivado. Contacta al administrador.'], 403);
        }

        // Un token por usuario para la app: al iniciar sesión se revocan los anteriores
        $user->tokens()->where('name', self::TOKEN_NAME)->delete();
        $token = $user->createToken(self::TOKEN_NAME)->plainTextToken;

        return response()->json([
            'message' => 'Login exitoso',
            'access_token' => $token,
            'token_type' => 'Bearer',
            'user' => $this->perfil($user),
        ]);
    }

    public function me(Request $request): JsonResponse
    {
        return response()->json($this->perfil($request->user()));
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return response()->json(['message' => 'Sesión cerrada']);
    }

    /**
     * La tabla `usuarios` es compartida con el sistema principal de la escuela,
     * que guarda algunas contraseñas sin cifrar. Se aceptan ambos formatos:
     * hash bcrypt/argon (recomendado) o texto plano (compatibilidad).
     */
    private function passwordValido(string $ingresada, string $guardada): bool
    {
        if ($guardada === '') {
            return false;
        }

        $info = password_get_info($guardada);
        if (($info['algo'] ?? null) !== null && $info['algo'] !== 0) {
            return Hash::check($ingresada, $guardada);
        }

        return hash_equals($guardada, $ingresada);
    }

    private function perfil(User $user): array
    {
        return [
            'id' => $user->id,
            'nombre' => $user->nombre,
            'usuario' => $user->usuario,
            'rol' => $user->rol,
        ];
    }
}
