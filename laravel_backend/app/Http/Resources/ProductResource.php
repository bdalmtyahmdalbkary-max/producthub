<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ProductResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'category' => $this->category,
            'price' => (float) $this->price,
            'description' => $this->description,
            'image_url' => $this->image_url,
            'stock' => $this->stock,
            'is_favorite' => (bool) ($this->is_favorite ?? false),
        ];
    }
}