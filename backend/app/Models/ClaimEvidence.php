<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ClaimEvidence extends Model
{
    protected $table = 'claim_evidence';

    protected $fillable = ['path'];

    protected $hidden = ['path'];
}
