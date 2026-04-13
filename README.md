# ArcaPay - Script MTA:SA

Entrega automatica de produtos para servidores MTA:SA.

## Instalacao
1. Coloque a pasta `arcapay` em `mods/deathmatch/resources/`
2. `start arcapay` no console ou `mtaserver.conf`
3. Gere token em **Integracoes > Scripts** no ArcaPay
4. Cole no `config.lua`

## Comandos
| Comando | Exemplo |
|---------|---------|
| `givemoney` | `givemoney $serial 5000` |
| `takemoney` | `takemoney $serial 2000` |
| `giveweapon` | `giveweapon $serial 31 200` |
| `setgroup` | `setgroup $serial vip` |
| `removegroup` | `removegroup $serial vip` |
| `notify` | `notify $serial Seu VIP foi ativado!` |

## Identificadores
- `serial` — Serial do MTA (padrao)
- `account` — Nome da conta MTA
- `name` — Nome do jogador
