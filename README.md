# 4Kcine Catalog MCP

[![Glama MCP Connector](https://glama.ai/mcp/connectors/com.4kcine/catalog/badges/score.svg)](https://glama.ai/mcp/connectors/com.4kcine/catalog)

Companion manifest, client setup guide, and live handshake verifier for the remote **4Kcine Catalog** MCP server (`com.4kcine/catalog`).

The remote MCP endpoint (`https://4kcine.com/mcp`) is hosted and operated by [4Kcine](https://4kcine.com). This repository contains the official Registry manifest (`server.json`), client setup templates, and a zero-dependency handshake script (`scripts/verify-handshake.sh`) under the MIT License. Full live tool JSON Schemas are served dynamically via anonymous `tools/list` on the endpoint.

## What It Does

4Kcine models every film or series entry at the **release-row** level so AI clients can verify exact technical release metadata instead of guessing from titles or stitched summaries.

- **Same-Row Release Spec Verification**: Compound spec conditions (`4K`, `HDR`, `Dolby Vision`, `REMUX`, `Blu-ray`, `Atmos`, `Mandarin`, `Chinese subtitles`) must all be satisfied by the same release row, never combined across separate rows. Unconfirmed fields remain explicitly listed in `unknownFields`, and full sanitized release filenames are returned without truncation.
- **Independent Three-Source Ratings**: Douban, TMDB, and IMDb scores are returned separately with vote counts and low-vote `reference` markers. Scores are never averaged.
- **Verified Collection Boundaries**: Movie collection queries distinguish verified TMDB member snapshots (`checked`) from catalog-only associations (`unknown`) and never claim completeness without verification.

## Endpoints and Discovery

| Resource | URL |
| --- | --- |
| MCP Endpoint (Streamable HTTP POST) | `https://4kcine.com/mcp` |
| Public Server Card | `https://4kcine.com/.well-known/mcp/server-card.json` |
| OAuth Protected Resource Metadata | `https://4kcine.com/.well-known/oauth-protected-resource/mcp` |
| Documentation | `https://docs.4kcine.com/` |
| Web Catalog | `https://4kcine.com` |

Protocol version: `2025-11-25` (Streamable HTTP POST, no persistent SSE subscription).

## Free Quota and Authentication

- **Anonymous Discovery**: `initialize`, `tools/list`, and `ping` work without authentication.
- **Live Read-Only Calls (`catalog.read`)**: Require a free registered 4Kcine account.
  - **Free tier**: `20` read-only MCP calls per day per account (resets at `00:00 UTC`), subject to a `400` calls/day site-wide free pool, `6` requests/minute, and concurrency `1`.
  - **Active 4Kcine members**: Standard catalog capacity (`30` requests/minute, concurrency `2`, no daily read cap).
- **OAuth 2.1**: Supports Client ID Metadata Documents (CIMD) with PKCE `S256` (no Dynamic Client Registration / DCR). Recommended for web chat clients that cannot store custom headers.
- **Bearer API Key**: Generate a read-only (`catalog.read`) key at [4kcine.com/ai](https://4kcine.com/ai), store it in `CINE_API_KEY`, and pass `Authorization: Bearer <key>`. Keys and OAuth connections can be rotated or revoked anytime at [4kcine.com/account/ai](https://4kcine.com/account/ai).

## Read-Only Tools

All four public catalog tools are marked `readOnlyHint: true` and `idempotentHint: true`. Full live input and output JSON Schemas are returned dynamically by anonymous `tools/list` on `https://4kcine.com/mcp` (verifiable with `./scripts/verify-handshake.sh`).

| Tool | Purpose | Key Parameters |
| --- | --- | --- |
| `search_titles` | Find up to 10 title candidates by explicit title, year, season, and same-row spec conditions (no full-catalog enumeration or pagination cursor). | `query` (required), `interpret` (`auto` \| `literal` \| `conditions`), `limit` (`1`–`10`, default `5`) |
| `get_title` | Paginate all release rows for one `movieId` (conditions add a `matched` flag without hiding rows), or batch-verify same-row conditions across `1`–`10` explicit `movieIds`. | `movieId` + optional `conditions`, `pageSize` (`1`–`20`, default `10`), `cursor`; or `movieIds` (`1`–`10`) + `conditions` |
| `compare_versions` | Compare labeled spec fields side by side across two explicit `(movieId, versionRef)` pairs; missing labels stay unknown. | `versions` (array of 2 `{ movieId, versionRef }` objects) |
| `get_collection` | Inspect a TMDB movie collection by `collectionId` (from `collections` metadata), returning member release status, inventory, and same-row spec coverage. | `collectionId` (required), `conditions`, `pageSize` (`1`–`20`, default `10`), `cursor` |

Core media `conditions` fields (evaluated against the same release row; inspect live `tools/list` for full JSON Schemas):

- `quality`: `4k`, `1080p`, `hdr`, `dv`, `remux`, `bluray`
- `audio`: `mandarin`, `atmos`
- `subtitles`: `zh`

## Client Setup

Generate an API key at [4kcine.com/ai](https://4kcine.com/ai) and export it as `CINE_API_KEY` for header-based clients, or use OAuth 2.1 on Claude.ai.

### Claude Code

Add to `.mcp.json`:

```json
{
  "mcpServers": {
    "4kcine": {
      "type": "http",
      "url": "https://4kcine.com/mcp",
      "headers": {
        "Authorization": "Bearer ${CINE_API_KEY}"
      }
    }
  }
}
```

Or add via CLI (pass `--scope user` to enable across projects):

```bash
claude mcp add --transport http 4kcine https://4kcine.com/mcp \
  --header 'Authorization: Bearer ${CINE_API_KEY}'
```

### Cursor

Add to `.cursor/mcp.json` (project) or `~/.cursor/mcp.json` (global):

```json
{
  "mcpServers": {
    "4kcine": {
      "url": "https://4kcine.com/mcp",
      "headers": {
        "Authorization": "Bearer ${env:CINE_API_KEY}"
      }
    }
  }
}
```

### VS Code

Add to `.vscode/mcp.json` (prompts securely for the key on first start):

```json
{
  "inputs": [
    {
      "type": "promptString",
      "id": "cine-api-key",
      "description": "4Kcine API Key",
      "password": true
    }
  ],
  "servers": {
    "4kcine": {
      "type": "http",
      "url": "https://4kcine.com/mcp",
      "headers": {
        "Authorization": "Bearer ${input:cine-api-key}"
      }
    }
  }
}
```

### Codex

Add to `~/.codex/config.toml`:

```toml
[mcp_servers.4kcine]
url = "https://4kcine.com/mcp"
bearer_token_env_var = "CINE_API_KEY"
```

### Claude.ai

1. Open **Customize -> Connectors** and select **Add custom connector**.
2. Set the server URL to `https://4kcine.com/mcp`.
3. Under **Sign-in method**, choose **OAuth**, and under **OAuth client**, keep **Use Claude's published identity** (CIMD; DCR is not enabled).
4. Approve `catalog.read` on the 4Kcine authorization page.

After connecting, verify with a live read query such as `"Interstellar 2014"` rather than relying solely on a connected badge.

## Verify Live Handshake

Run the included script (`curl` only, no credentials required) to verify anonymous `initialize`, `ping`, and `tools/list` against `https://4kcine.com/mcp`:

```bash
./scripts/verify-handshake.sh
```

## Privacy, Attribution, and License

- **Data Scope**: Read-only catalog queries return structured title identities, independent three-source ratings, collection metadata, labeled release specs, full sanitized filenames, `unknownFields`, and canonical 4Kcine web URLs. Queries do not run live LLMs.
- **TMDB Attribution**: This service uses the TMDB API but is not endorsed or certified by TMDB.
- **Hosted Service and License**: The remote MCP service is hosted and operated by 4Kcine at `https://4kcine.com/mcp`. The manifest, documentation, and verification script in this repository are licensed under the [MIT License](./LICENSE).

---

## 中文简介

本仓库是 [4Kcine](https://4kcine.com) 远程只读目录 MCP 服务（`https://4kcine.com/mcp`）的官方伴生清单、接入文档与探活脚本仓，完整实时工具 JSON Schema 由线上匿名 `tools/list` 动态返回。

- **核心能力**：面向 4K / HDR / 杜比视界 / 全景声 / 音轨与字幕的版本行级规格核验（所有复合条件须由同一版本行满足，未知字段如实保留），并独立返回豆瓣 / TMDB / IMDb 三源评分（永不平均）。
- **额度与认证**：匿名可完成 `initialize`、`ping` 与 `tools/list` 握手；注册免费 4Kcine 账号即可凭 `catalog.read` 每日免费只读查验 20 次（UTC 零点重置，全站免费池 400 次 / 日，6 次 / 分钟，并发 1），支持 OAuth 2.1（CIMD + PKCE S256）或 Bearer API Key。
- **接入与文档**：[AI 接入页](https://4kcine.com/ai) · [接口文档](https://docs.4kcine.com/) · [Glama 目录](https://glama.ai/mcp/connectors/com.4kcine/catalog)
