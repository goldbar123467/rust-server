/**
 * Item API Contracts
 * 
 * Zod schemas for item-related API endpoints.
 */

import { z } from 'zod';

/**
 * Item type enum
 */
export const ItemTypeSchema = z.enum([
  'KIT',
  'VIP',
  'SKIN',
  'CURRENCY',
  'SUBSCRIPTION',
]);

export type ItemType = z.infer<typeof ItemTypeSchema>;

/**
 * Item schema
 */
export const ItemSchema = z.object({
  id: z.string(),
  slug: z.string(),
  name: z.string(),
  description: z.string().optional(),
  priceUsd: z.number().int().positive(),
  type: ItemTypeSchema,
  imageUrl: z.string().url().optional(),
  featured: z.boolean().default(false),
  active: z.boolean().default(true),
});

export type Item = z.infer<typeof ItemSchema>;

/**
 * Item list response
 */
export const ItemListResponseSchema = z.object({
  items: z.array(ItemSchema),
  total: z.number().int(),
  page: z.number().int(),
  pageSize: z.number().int(),
});

export type ItemListResponse = z.infer<typeof ItemListResponseSchema>;

/**
 * Item list query params
 */
export const ItemListQuerySchema = z.object({
  type: ItemTypeSchema.optional(),
  featured: z.boolean().optional(),
  page: z.number().int().positive().default(1),
  pageSize: z.number().int().positive().max(100).default(20),
});

export type ItemListQuery = z.infer<typeof ItemListQuerySchema>;
