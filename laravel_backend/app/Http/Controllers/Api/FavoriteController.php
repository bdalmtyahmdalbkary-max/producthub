<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\ProductResource;
use App\Models\Product;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class FavoriteController extends Controller
{
    /**
     * GET /api/favorites (auth:sanctum)
     */
    public function index(Request $request): JsonResponse
    {
        $favorites = $request->user()
            ->favorites()
            ->orderBy('products.name')
            ->get()
            ->each(fn (Product $product) => $product->is_favorite = true);

        return response()->json([
            'data' => ProductResource::collection($favorites),
            'meta' => ['total' => $favorites->count()],
        ]);
    }

    /**
     * POST /api/favorites/{product} (auth:sanctum)
     * Authorization is implicit: the row is always written for the
     * authenticated user, never for an id sent by the client.
     */
    public function store(Request $request, Product $product): JsonResponse
    {
        $request->user()->favorites()->syncWithoutDetaching([$product->id]);

        return response()->json([
            'message' => 'Product added to favorites.',
            'product_id' => $product->id,
        ], 201);
    }

    /**
     * DELETE /api/favorites/{product} (auth:sanctum)
     */
    public function destroy(Request $request, Product $product): JsonResponse
    {
        $request->user()->favorites()->detach($product->id);

        return response()->json(['message' => 'Product removed from favorites.']);
    }
}