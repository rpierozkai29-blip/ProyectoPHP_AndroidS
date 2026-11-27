<?php

namespace Tests\Feature;

use Illuminate\Database\Schema\Blueprint;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class AuthTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        // La tabla `usuarios` pertenece a la BD existente; se recrea para las pruebas
        Schema::create('usuarios', function (Blueprint $table) {
            $table->id();
            $table->string('nombre');
            $table->string('usuario')->unique();
            $table->string('password');
            $table->string('rol')->default('ADMIN');
            $table->boolean('activo')->default(true);
            $table->integer('rol_id')->nullable();
        });

        DB::table('usuarios')->insert([
            ['nombre' => 'Admin', 'usuario' => 'admin', 'password' => 'secreto1', 'rol' => 'ADMIN', 'activo' => 1],
            ['nombre' => 'Hash', 'usuario' => 'hash', 'password' => Hash::make('secreto2'), 'rol' => 'AUDITOR', 'activo' => 1],
            ['nombre' => 'Inactivo', 'usuario' => 'baja', 'password' => 'secreto3', 'rol' => 'VENDEDOR', 'activo' => 0],
        ]);
    }

    public function test_login_con_password_en_texto_plano(): void
    {
        $this->postJson('/api/login', ['usuario' => 'admin', 'password' => 'secreto1'])
            ->assertOk()
            ->assertJsonStructure(['access_token', 'user' => ['id', 'nombre', 'usuario', 'rol']])
            ->assertJsonMissingPath('user.password');
    }

    public function test_login_con_password_cifrada(): void
    {
        $this->postJson('/api/login', ['usuario' => 'hash', 'password' => 'secreto2'])->assertOk();
    }

    public function test_password_incorrecta_es_rechazada(): void
    {
        $this->postJson('/api/login', ['usuario' => 'admin', 'password' => 'otra'])->assertUnauthorized();
        $this->postJson('/api/login', ['usuario' => 'noexiste', 'password' => 'x'])->assertUnauthorized();
    }

    public function test_usuario_inactivo_no_puede_ingresar(): void
    {
        $this->postJson('/api/login', ['usuario' => 'baja', 'password' => 'secreto3'])->assertForbidden();
    }

    public function test_login_bloquea_tras_cinco_intentos(): void
    {
        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/login', ['usuario' => 'admin', 'password' => 'mal']);
        }

        $this->postJson('/api/login', ['usuario' => 'admin', 'password' => 'secreto1'])->assertStatus(429);
    }

    public function test_rutas_protegidas_requieren_token(): void
    {
        $this->getJson('/api/me')->assertUnauthorized();
        $this->getJson('/api/reportes/resumen/kpis')->assertUnauthorized();
    }

    public function test_me_y_logout_revocan_el_token(): void
    {
        $token = $this->postJson('/api/login', ['usuario' => 'admin', 'password' => 'secreto1'])
            ->json('access_token');

        $this->withToken($token)->getJson('/api/me')->assertOk()->assertJsonPath('usuario', 'admin');
        $this->withToken($token)->postJson('/api/logout')->assertOk();

        $this->assertDatabaseCount('personal_access_tokens', 0);
    }
}
