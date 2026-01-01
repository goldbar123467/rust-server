# Events System

Scheduled events, drops, and automated server management.

## Event Types

### 1. Server Wipes

Automated wipe scheduling and execution.

```typescript
interface WipeEvent {
  type: 'WIPE';
  wipeType: 'map' | 'full';  // Map only or include blueprints
  scheduledFor: Date;
  announcements: {
    timing: string;  // e.g., "24h", "1h", "10m"
    message: string;
  }[];
}
```

**Wipe Schedule:**
- Map wipe: Every Thursday 2:00 PM EST
- BP wipe: First Thursday of month

**Automation:**
1. 24h before: Announcement in Discord + in-game
2. 1h before: Warning message every 15 minutes
3. 10m before: Final warning
4. Wipe time: Execute wipe script
5. Post-wipe: Update server description, notify Discord

### 2. Item Drops

Scheduled item giveaways for online players.

```typescript
interface DropEvent {
  type: 'DROP';
  items: {
    shortname: string;
    amount: number;
    chance: number;  // 0-1, probability per player
  }[];
  requirements: {
    minPlaytime?: number;  // Minutes online this wipe
    vipOnly?: boolean;
  };
}
```

**Drop Types:**
- **Random Drops**: Hourly chance for online players
- **Peak Hour Drops**: Guaranteed drops during high population
- **VIP Drops**: Exclusive drops for subscribers

### 3. Sales Events

Automated sale activation/deactivation.

```typescript
interface SaleEvent {
  type: 'SALE';
  discountPercent: number;
  items: string[];  // Item IDs or 'all'
  startsAt: Date;
  endsAt: Date;
}
```

**Scheduled Sales:**
- Wipe day: 20% off kits
- Weekends: 10% off VIP
- Holidays: Custom promotions

### 4. Announcements

Scheduled server messages.

```typescript
interface AnnouncementEvent {
  type: 'ANNOUNCEMENT';
  message: string;
  channels: ('ingame' | 'discord' | 'website')[];
  repeat?: {
    interval: string;  // e.g., "1h"
    until: Date;
  };
}
```

---

## Event Scheduling

### Cron-Based Scheduling

```typescript
// Example event schedule
const SCHEDULE = {
  // Wipe announcements
  'wipe-24h': '0 14 * * 3',  // Wednesday 2 PM (24h before)
  'wipe-1h': '0 13 * * 4',   // Thursday 1 PM (1h before)
  'wipe': '0 14 * * 4',      // Thursday 2 PM
  
  // Drops
  'hourly-drop': '0 * * * *',  // Every hour
  'peak-drop': '0 20 * * *',   // 8 PM daily
  
  // Maintenance
  'backup': '0 */6 * * *',     // Every 6 hours
  'restart': '0 6 * * *',      // 6 AM daily
};
```

### Event Queue

Events are processed through a job queue:

1. **Scheduler** adds events to queue at scheduled time
2. **Worker** picks up events and executes
3. **Retry logic** handles failures
4. **Logging** tracks all event execution

---

## Implementation

### Database Schema

```prisma
model ScheduledEvent {
  id            String      @id
  type          EventType
  data          Json
  scheduledFor  DateTime
  executedAt    DateTime?
  status        EventStatus
  error         String?
}
```

### Worker Process

```typescript
// Pseudo-code for event worker
async function processEvent(event: ScheduledEvent) {
  switch (event.type) {
    case 'WIPE':
      await executeWipe(event.data);
      break;
    case 'DROP':
      await executeDrop(event.data);
      break;
    case 'SALE':
      await activateSale(event.data);
      break;
    case 'ANNOUNCEMENT':
      await sendAnnouncement(event.data);
      break;
  }
}
```

### RCON Integration

Events that affect the game server use RCON:

```typescript
async function executeWipe(data: WipeEventData) {
  // 1. Save server
  await rcon.send('server.save');
  
  // 2. Kick all players
  await rcon.send('kickall "Server wiping..."');
  
  // 3. Stop server
  await systemctl.stop('rust-server');
  
  // 4. Run wipe script
  await exec(`/home/rust/scripts/wipe.sh ${data.wipeType}`);
  
  // 5. Start server
  await systemctl.start('rust-server');
  
  // 6. Notify Discord
  await discord.send('Server wipe complete!');
}
```

---

## Monitoring

### Event Dashboard

Track event execution:
- Scheduled events (upcoming)
- Running events (in progress)
- Completed events (history)
- Failed events (errors)

### Alerts

Notify admins on:
- Event failure
- Wipe completion
- Unusual activity

### Metrics

- Events executed per day
- Average execution time
- Failure rate
- Player engagement during events

---

## Future Features

### Dynamic Events
- Population-based drop rates
- Adaptive sale timing
- Weather/time-based events

### Player-Triggered Events
- Raid alerts
- Base decay warnings
- Achievement unlocks

### Integration Events
- Twitch drops
- Discord activity rewards
- Steam achievement sync
