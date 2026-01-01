/**
 * VIP Tier Definitions
 * 
 * Defines VIP subscription tiers and their benefits.
 */

export interface VipBenefit {
  /** Benefit identifier */
  id: string;
  /** Display name */
  name: string;
  /** Description */
  description: string;
}

export interface VipTier {
  /** Unique tier identifier */
  id: string;
  /** Display name */
  name: string;
  /** Description */
  description: string;
  /** Monthly price in USD cents */
  priceUsd: number;
  /** Oxide group name */
  oxideGroup: string;
  /** Benefits included */
  benefits: VipBenefit[];
  /** Color for display (hex) */
  color: string;
  /** Badge/icon URL */
  badgeUrl?: string;
}

/**
 * All VIP tiers (ordered by price)
 */
export const VIP_TIERS: Record<string, VipTier> = {
  'vip-bronze': {
    id: 'vip-bronze',
    name: 'Bronze VIP',
    description: 'Basic VIP benefits',
    priceUsd: 499, // $4.99/month
    oxideGroup: 'vip.bronze',
    color: '#CD7F32',
    benefits: [
      { id: 'queue-skip', name: 'Queue Skip', description: 'Skip the server queue' },
      { id: 'kit-daily', name: 'Daily Kit', description: 'Claim a daily resource kit' },
      { id: 'homes-3', name: '3 Homes', description: 'Set up to 3 teleport homes' },
    ],
  },
  
  'vip-silver': {
    id: 'vip-silver',
    name: 'Silver VIP',
    description: 'Enhanced VIP benefits',
    priceUsd: 999, // $9.99/month
    oxideGroup: 'vip.silver',
    color: '#C0C0C0',
    benefits: [
      { id: 'queue-skip', name: 'Queue Skip', description: 'Skip the server queue' },
      { id: 'kit-daily', name: 'Daily Kit', description: 'Claim an enhanced daily kit' },
      { id: 'homes-5', name: '5 Homes', description: 'Set up to 5 teleport homes' },
      { id: 'tp-cooldown', name: 'Reduced TP Cooldown', description: '50% reduced teleport cooldown' },
      { id: 'backpack', name: 'Backpack', description: 'Extra inventory rows' },
    ],
  },
  
  'vip-gold': {
    id: 'vip-gold',
    name: 'Gold VIP',
    description: 'Premium VIP benefits',
    priceUsd: 1999, // $19.99/month
    oxideGroup: 'vip.gold',
    color: '#FFD700',
    benefits: [
      { id: 'queue-skip', name: 'Queue Skip', description: 'Skip the server queue' },
      { id: 'kit-daily', name: 'Premium Daily Kit', description: 'Claim a premium daily kit' },
      { id: 'homes-10', name: '10 Homes', description: 'Set up to 10 teleport homes' },
      { id: 'tp-cooldown', name: 'No TP Cooldown', description: 'No teleport cooldown' },
      { id: 'backpack-large', name: 'Large Backpack', description: 'Maximum extra inventory' },
      { id: 'skin-box', name: 'Skin Box', description: 'Access to exclusive skins' },
      { id: 'chat-color', name: 'Gold Chat', description: 'Gold name in chat' },
    ],
  },
};

/**
 * Generate RCON commands to add user to VIP group
 */
export function generateVipCommands(tier: VipTier, steamId: string): string[] {
  return [
    `oxide.usergroup add ${steamId} ${tier.oxideGroup}`,
  ];
}

/**
 * Generate RCON commands to remove user from VIP group
 */
export function generateVipRemovalCommands(tier: VipTier, steamId: string): string[] {
  return [
    `oxide.usergroup remove ${steamId} ${tier.oxideGroup}`,
  ];
}
