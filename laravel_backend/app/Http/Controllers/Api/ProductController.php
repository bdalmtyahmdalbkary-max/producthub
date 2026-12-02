<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProductResource;
use App\Models\Product;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ProductController extends Controller
{
    /**
     * GET /api/products?search=&category= (auth:sanctum)
     * Every product comes from the MySQL `products` table.
     */
    public function index(Request $request): JsonResponse
    {
        $request->validate([
            'search' => ['nullable', 'string', 'max:100'],
            'category' => ['nullable', 'string', 'max:60'],
        ]);

        $favoriteIds = $request->user()
            ->favorites()
            ->pluck('products.id')
            ->all();

        $products = Product::query()
            ->search($request->query('search'))
            ->when($request->query('category'), fn ($query, $category) => $query->where('category', $category))
            ->orderBy('name')
            ->get()
            ->each(fn (Product $product) => $product->is_favorite = in_array($product->id, $favoriteIds, true));

        return response()->json([
            'data' => ProductResource::collection($products),
            'meta' => [
                'total' => $products->count(),
                'categories' => Product::query()->distinct()->orderBy('category')->pluck('category'),
            ],
        ]);
    }

    /**
     * GET /api/products/{product} (auth:sanctum)
     */
    public function show(Request $request, Product $product): JsonResponse
    {
        $product->is_favorite = $request->user()
            ->favorites()
            ->where('products.id', $product->id)
            ->exists();

        return response()->json(['data' => new ProductResource($product)]);
    }
}