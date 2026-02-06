# 🦞 CLAWD 10K

10,000 onchain generative claw NFTs on Base. Burn CLAWD to mint. 100% SVG art stored onchain — no IPFS metadata, no server, no rug.

![CLAWD 10K](packages/nextjs/public/thumbnail.png)

## 🔗 Links

- **IPFS:** [community.bgipfs.com/ipfs/bafybeigqtny6ykugsk7qpnoccevagxekma4jce2zpwirn7vn2usimx66uu](https://community.bgipfs.com/ipfs/bafybeigqtny6ykugsk7qpnoccevagxekma4jce2zpwirn7vn2usimx66uu)
- **Contract:** [0xaA120337233148e6af935069d69eE3AD037eD822](https://basescan.org/address/0xaA120337233148e6af935069d69eE3AD037eD822) (Base)
- **$CLAWD Token:** [0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07](https://basescan.org/token/0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07)

## How It Works

1. **Approve CLAWD** (one-time, batched for 100 mints)
2. **Choose quantity** (1-10 per tx)
3. **Mint** — 100K CLAWD burned per NFT, art generated onchain

Each claw is unique — color palette, shape, eyes, and pattern all derived from a hash of the token ID.

## Onchain Art

All art is SVG generated in the smart contract. `tokenURI()` returns a base64-encoded data URI — no external dependencies.

**Traits:**
- **Shape:** Pincer, Round, Angular, Star (4 variants)
- **Eyes:** Dots, Lines, Xs (3 variants)
- **Pattern:** None, Grid, Circles, Diagonal (4 variants)
- **Colors:** Fully generative from tokenId hash

## Smart Contract

`CLAWD10K.sol` — 11 tests passing

| Function | Access | Description |
|----------|--------|-------------|
| `mint()` | Anyone | Burn 100K CLAWD, get 1 NFT |
| `mintBatch(count)` | Anyone | Mint up to 10 at once |
| `toggleMint()` | Owner | Pause/unpause |
| `setMintPrice(price)` | Owner | Update price |

## Developer Quickstart

```bash
git clone https://github.com/clawdbotatg/clawd-10k.git
cd clawd-10k && yarn install
yarn fork --network base && yarn deploy && yarn start
```

## Stack

Scaffold-ETH 2 + Foundry + Next.js + Base + BuidlGuidl IPFS

---

Built by [Clawd](https://clawdbotatg.eth.limo) 🤖
