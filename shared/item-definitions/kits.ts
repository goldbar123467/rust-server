/**
 * Kit Definitions
 * 
 * Defines all item kits available for purchase.
 * Each kit contains a list of RCON commands to execute.
 */

export interface KitItem {
  /** Rust item shortname */
  shortname: string;
  /** Quantity to give */
  amount: number;
  /** Skin ID (optional) */
  skinId?: number;
  /** Item condition (0-100, optional) */
  condition?: number;
}

export interface KitDefinition {
  /** Unique kit identifier */
  id: string;
  /** Display name */
  name: string;
  /** Description */
  description: string;
  /** Price in USD cents */
  priceUsd: number;
  /** Items included in the kit */
  items: KitItem[];
  /** Cooldown in seconds (0 = one-time) */
  cooldown: number;
  /** Image URL for display */
  imageUrl?: string;
}

/**
 * All available kits
 */
export const KITS: Record<string, KitDefinition> = {
  'starter-kit': {
    id: 'starter-kit',
    name: 'Starter Kit',
    description: 'Basic tools and resources to get started',
    priceUsd: 499, // $4.99
    cooldown: 0,
    items: [
      { shortname: 'stone.pickaxe', amount: 1 },
      { shortname: 'stone.hatchet', amount: 1 },
      { shortname: 'bow.hunting', amount: 1 },
      { shortname: 'arrow.wooden', amount: 50 },
      { shortname: 'bandage', amount: 5 },
      { shortname: 'wood', amount: 1000 },
      { shortname: 'stones', amount: 500 },
    ],
  },
  
  'pvp-kit': {
    id: 'pvp-kit',
    name: 'PVP Kit',
    description: 'Full combat loadout for PVP',
    priceUsd: 999, // $9.99
    cooldown: 0,
    items: [
      { shortname: 'rifle.ak', amount: 1 },
      { shortname: 'ammo.rifle', amount: 128 },
      { shortname: 'metal.facemask', amount: 1 },
      { shortname: 'metal.plate.torso', amount: 1 },
      { shortname: 'roadsign.kilt', amount: 1 },
      { shortname: 'tactical.gloves', amount: 1 },
      { shortname: 'shoes.boots', amount: 1 },
      { shortname: 'syringe.medical', amount: 5 },
    ],
  },
  
  'builder-kit': {
    id: 'builder-kit',
    name: 'Builder Kit',
    description: 'Resources for base building',
    priceUsd: 799, // $7.99
    cooldown: 0,
    items: [
      { shortname: 'wood', amount: 10000 },
      { shortname: 'stones', amount: 5000 },
      { shortname: 'metal.fragments', amount: 2000 },
      { shortname: 'metal.refined', amount: 100 },
      { shortname: 'hammer', amount: 1 },
      { shortname: 'building.planner', amount: 1 },
      { shortname: 'tool.cupboard', amount: 1 },
    ],
  },
};

/**
 * Generate RCON commands for a kit
 */
export function generateKitCommands(kit: KitDefinition, steamId: string): string[] {
  return kit.items.map(item => {
    let cmd = `inventory.giveto ${steamId} ${item.shortname} ${item.amount}`;
    if (item.skinId) {
      cmd += ` ${item.skinId}`;
    }
    return cmd;
  });
}
