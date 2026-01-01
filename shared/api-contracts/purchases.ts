/**
 * Purchase API Contracts
 * 
 * Zod schemas for purchase-related API endpoints.
 */

import { z } from 'zod';

/**
 * Purchase status enum
 */
export const PurchaseStatusSchema = z.enum([
  'PENDING',
  'COMPLETED',
  'FAILED',
  'REFUNDED',
]);

export type PurchaseStatus = z.infer<typeof PurchaseStatusSchema>;

/**
 * Create checkout request
 */
export const CreateCheckoutRequestSchema = z.object({
  itemId: z.string(),
  steamId: z.string().regex(/^\d{17}$/, 'Invalid Steam ID'),
  successUrl: z.string().url(),
  cancelUrl: z.string().url(),
});

export type CreateCheckoutRequest = z.infer<typeof CreateCheckoutRequestSchema>;

/**
 * Create checkout response
 */
export const CreateCheckoutResponseSchema = z.object({
  checkoutUrl: z.string().url(),
  sessionId: z.string(),
});

export type CreateCheckoutResponse = z.infer<typeof CreateCheckoutResponseSchema>;

/**
 * Purchase schema
 */
export const PurchaseSchema = z.object({
  id: z.string(),
  userId: z.string(),
  itemId: z.string(),
  amountUsd: z.number().int().positive(),
  status: PurchaseStatusSchema,
  createdAt: z.string().datetime(),
  completedAt: z.string().datetime().optional(),
});

export type Purchase = z.infer<typeof PurchaseSchema>;

/**
 * Purchase list response
 */
export const PurchaseListResponseSchema = z.object({
  purchases: z.array(PurchaseSchema),
  total: z.number().int(),
});

export type PurchaseListResponse = z.infer<typeof PurchaseListResponseSchema>;

/**
 * Stripe webhook event (simplified)
 */
export const StripeWebhookEventSchema = z.object({
  id: z.string(),
  type: z.string(),
  data: z.object({
    object: z.record(z.unknown()),
  }),
});

export type StripeWebhookEvent = z.infer<typeof StripeWebhookEventSchema>;
