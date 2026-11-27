<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;

/**
 * Usuario del sistema de la escuela (tabla existente `usuarios`).
 *
 * @property int $id
 * @property string $nombre
 * @property string $usuario
 * @property string $password
 * @property string $rol ADMIN | VENDEDOR | COORDINADOR | AUDITOR
 * @property bool $activo
 */
#[Fillable(['nombre', 'usuario', 'password', 'rol', 'activo', 'rol_id'])]
#[Hidden(['password'])]
class User extends Authenticatable
{
    use HasApiTokens;

    protected $table = 'usuarios';

    public $timestamps = false;

    /** La tabla no tiene columna remember_token. */
    protected $rememberTokenName = '';

    protected function casts(): array
    {
        return [
            'activo' => 'boolean',
        ];
    }
}
