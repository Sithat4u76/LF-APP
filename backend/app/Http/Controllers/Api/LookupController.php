<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\Location;

class LookupController extends Controller
{
    public function index()
    {
        return response()->json([
            'categories' => Category::orderBy('name')->pluck('slug'),
            'locations' => Location::orderBy('name')->pluck('slug'),
        ]);
    }
}
