# TakoQ glossary (M3)
Owner: Arlyssa (Quality/Process)
Source: Figma + SRS • code names must watch this table

| UI / SRS term             | Code name                | Notes                                                         |
|---------------------------|--------------------------|---------------------------------------------------------------|
| Queue number              | `queueNo`                | Staff screens show #001. The TV shows 001 without #.          |
| Customer name             | `customerName`           | Optional                                                      |
| Order items               | `items`                  | `{ name, unitPrice, qty }`                                    |
| Preparing                 | `PREPARING`              | Status                                                        |
| Ready / Ready for pickup  | `READY`                  | Status                                                        |
| Created time              | `createdAt`              | -                                                             |
| Ready time                | `readyAt`                | Set on Mark as Ready                                          |
| Elapsed                   | derived from `createdAt` | Not a stored field                                            |
| AI Smart Queue Estimate   | `AiWaitTimeBanner`       | Shared widget (Ryea)                                          |
| Confirm & send to kitchen | `confirmAndSend()`       | New order                                                     |
| Mark as Ready             | `markReady()`            | Kitchen                                                       |
| Staff Portal / Counter 01 | stub labels              | Ok for M3                                                     |

## M3 rule
Status flow only: **PREPARING → READY**