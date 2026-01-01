/**
 * Grant Types
 * 
 * Defines how entitlements are delivered to players.
 */

/**
 * Types of grants that can be made
 */
export enum GrantType {
  /** Give items via RCON inventory.giveto */
  ITEM_KIT = 'ITEM_KIT',
  /** Add to Oxide group */
  VIP_ROLE = 'VIP_ROLE',
  /** Add in-game currency (Economics plugin) */
  CURRENCY = 'CURRENCY',
  /** Grant specific permission */
  PERMISSION = 'PERMISSION',
}

/**
 * Base grant interface
 */
export interface BaseGrant {
  type: GrantType;
  steamId: string;
}

/**
 * Item kit grant
 */
export interface ItemKitGrant extends BaseGrant {
  type: GrantType.ITEM_KIT;
  kitId: string;
  /** Pre-computed RCON commands */
  commands: string[];
}

/**
 * VIP role grant
 */
export interface VipRoleGrant extends BaseGrant {
  type: GrantType.VIP_ROLE;
  tierId: string;
  /** Oxide group to add */
  oxideGroup: string;
  /** When the VIP expires */
  expiresAt: Date;
}

/**
 * Currency grant
 */
export interface CurrencyGrant extends BaseGrant {
  type: GrantType.CURRENCY;
  /** Amount to add */
  amount: number;
  /** Currency type (default: 'default') */
  currencyType?: string;
}

/**
 * Permission grant
 */
export interface PermissionGrant extends BaseGrant {
  type: GrantType.PERMISSION;
  /** Permission node to grant */
  permission: string;
  /** When the permission expires (optional) */
  expiresAt?: Date;
}

/**
 * Union of all grant types
 */
export type Grant = ItemKitGrant | VipRoleGrant | CurrencyGrant | PermissionGrant;

/**
 * Generate RCON commands for a grant
 */
export function generateGrantCommands(grant: Grant): string[] {
  switch (grant.type) {
    case GrantType.ITEM_KIT:
      return grant.commands;
    
    case GrantType.VIP_ROLE:
      return [`oxide.usergroup add ${grant.steamId} ${grant.oxideGroup}`];
    
    case GrantType.CURRENCY:
      const currencyType = grant.currencyType || 'default';
      return [`economics.deposit ${grant.steamId} ${grant.amount}`];
    
    case GrantType.PERMISSION:
      return [`oxide.grant user ${grant.steamId} ${grant.permission}`];
    
    default:
      return [];
  }
}

/**
 * Generate RCON commands to revoke a grant
 */
export function generateRevokeCommands(grant: Grant): string[] {
  switch (grant.type) {
    case GrantType.VIP_ROLE:
      return [`oxide.usergroup remove ${grant.steamId} ${grant.oxideGroup}`];
    
    case GrantType.PERMISSION:
      return [`oxide.revoke user ${grant.steamId} ${grant.permission}`];
    
    // Item kits and currency cannot be revoked
    default:
      return [];
  }
}
