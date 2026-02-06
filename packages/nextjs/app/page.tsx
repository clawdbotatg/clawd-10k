"use client";

import { useState, useEffect } from "react";
import { Address } from "@scaffold-ui/components";
import type { NextPage } from "next";
import { formatUnits } from "viem";
import { useAccount } from "wagmi";
import {
  useScaffoldReadContract,
  useScaffoldWriteContract,
  useScaffoldEventHistory,
} from "~~/hooks/scaffold-eth";

const CLAWD_TOKEN = "0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07";
const NFT_ADDRESS = "0xaA120337233148e6af935069d69eE3AD037eD822";

const formatClawd = (value: bigint | undefined): string => {
  if (!value) return "0";
  const num = parseFloat(formatUnits(value, 18));
  if (num >= 1_000_000_000) return `${(num / 1_000_000_000).toFixed(2)}B`;
  if (num >= 1_000_000) return `${(num / 1_000_000).toFixed(2)}M`;
  if (num >= 1_000) return `${(num / 1_000).toFixed(1)}K`;
  return num.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const [isMinting, setIsMinting] = useState(false);
  const [isApproving, setIsApproving] = useState(false);
  const [batchSize, setBatchSize] = useState(1);
  const [clawdPrice, setClawdPrice] = useState(0);

  const { data: mintPrice } = useScaffoldReadContract({ contractName: "CLAWD10K", functionName: "mintPrice" });
  const { data: totalMinted } = useScaffoldReadContract({ contractName: "CLAWD10K", functionName: "totalMinted" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWD10K", functionName: "totalBurned" });
  const { data: mintActive } = useScaffoldReadContract({ contractName: "CLAWD10K", functionName: "mintActive" });
  const { data: remaining } = useScaffoldReadContract({ contractName: "CLAWD10K", functionName: "remainingSupply" });
  const { data: clawdBalance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "balanceOf", args: [address] });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, NFT_ADDRESS] });

  const { writeContractAsync: writeNft } = useScaffoldWriteContract("CLAWD10K");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");

  const { data: mintEvents } = useScaffoldEventHistory({
    contractName: "CLAWD10K", eventName: "Minted", fromBlock: 0n, watch: true,
  });

  useEffect(() => {
    const f = async () => {
      try {
        const r = await fetch(`https://api.dexscreener.com/latest/dex/tokens/${CLAWD_TOKEN}`);
        const d = await r.json();
        if (d.pairs?.[0]) setClawdPrice(parseFloat(d.pairs[0].priceUsd || "0"));
      } catch {}
    };
    f();
    const i = setInterval(f, 60000);
    return () => clearInterval(i);
  }, []);

  const totalCost = mintPrice ? mintPrice * BigInt(batchSize) : 0n;
  const needsApproval = !allowance || (totalCost > 0n && allowance < totalCost);

  const handleApprove = async () => {
    setIsApproving(true);
    try {
      const approveAmount = mintPrice ? mintPrice * 100n : 0n;
      await writeClawd({ functionName: "approve", args: [NFT_ADDRESS, approveAmount] });
    } catch (e) { console.error(e); }
    finally { setIsApproving(false); }
  };

  const handleMint = async () => {
    setIsMinting(true);
    try {
      if (batchSize === 1) {
        await writeNft({ functionName: "mint" });
      } else {
        await writeNft({ functionName: "mintBatch", args: [BigInt(batchSize)] });
      }
    } catch (e) { console.error(e); }
    finally { setIsMinting(false); }
  };

  const minted = Number(totalMinted || 0n);
  const supply = 10_000;
  const progress = (minted / supply) * 100;

  const toUsd = (v: bigint | undefined) => {
    if (!v || !clawdPrice) return "";
    return `~$${(parseFloat(formatUnits(v, 18)) * clawdPrice).toFixed(2)}`;
  };

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-3xl">

        {/* Hero */}
        <div className="text-center mb-8">
          <h1 className="text-4xl font-bold mb-2">🦞 CLAWD 10K</h1>
          <p className="text-lg opacity-60">10,000 onchain generative claws. Burn CLAWD to mint.</p>
          <p className="text-sm opacity-40">100% onchain SVG — no IPFS, no server, no rug.</p>
        </div>

        {/* Stats */}
        <div className="grid grid-cols-2 md:grid-cols-4 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-4 text-center">
            <p className="text-2xl font-bold text-primary">{minted.toLocaleString()}</p>
            <p className="text-xs opacity-60">Minted</p>
          </div>
          <div className="bg-base-200 rounded-xl p-4 text-center">
            <p className="text-2xl font-bold">{formatClawd(mintPrice)}</p>
            <p className="text-xs opacity-60">Per Mint {mintPrice && clawdPrice > 0 && `(${toUsd(mintPrice)})`}</p>
          </div>
          <div className="bg-base-200 rounded-xl p-4 text-center">
            <p className="text-2xl font-bold text-error">{formatClawd(totalBurned)}</p>
            <p className="text-xs opacity-60">CLAWD Burned</p>
          </div>
          <div className="bg-base-200 rounded-xl p-4 text-center">
            <p className="text-2xl font-bold">{Number(remaining || 0).toLocaleString()}</p>
            <p className="text-xs opacity-60">Remaining</p>
          </div>
        </div>

        {/* Progress */}
        <div className="mb-6">
          <div className="w-full bg-base-300 rounded-full h-3">
            <div
              className="bg-primary rounded-full h-3 transition-all"
              style={{ width: `${Math.max(progress, 0.5)}%` }}
            />
          </div>
          <div className="flex justify-between text-xs opacity-40 mt-1">
            <span>{progress.toFixed(2)}%</span>
            <span>{supply.toLocaleString()} total</span>
          </div>
        </div>

        {/* Mint controls */}
        <div className="bg-base-200 rounded-2xl p-6 mb-6">
          {address ? (
            <>
              <div className="flex items-center gap-3 mb-4">
                <label className="text-sm">Quantity:</label>
                <input
                  type="range"
                  min="1" max="10"
                  value={batchSize}
                  onChange={e => setBatchSize(parseInt(e.target.value))}
                  className="range range-primary range-sm flex-1"
                />
                <span className="badge badge-lg">{batchSize}</span>
              </div>
              <div className="text-center mb-4">
                <span className="text-lg font-bold">{formatClawd(totalCost)} CLAWD</span>
                {totalCost > 0n && clawdPrice > 0 && (
                  <span className="text-sm opacity-40 ml-2">({toUsd(totalCost)})</span>
                )}
              </div>
              <div className="text-center text-xs opacity-40 mb-3">
                Balance: {formatClawd(clawdBalance)} CLAWD
              </div>
              {needsApproval ? (
                <button className="btn btn-primary w-full" disabled={isApproving} onClick={handleApprove}>
                  {isApproving ? <><span className="loading loading-spinner loading-xs" /> Approving...</> : "Approve CLAWD"}
                </button>
              ) : (
                <button
                  className="btn btn-primary w-full btn-lg"
                  disabled={isMinting || !mintActive || minted >= supply}
                  onClick={handleMint}
                >
                  {isMinting ? (
                    <><span className="loading loading-spinner" /> Minting...</>
                  ) : !mintActive ? (
                    "Minting Paused"
                  ) : minted >= supply ? (
                    "Sold Out!"
                  ) : (
                    `Mint ${batchSize} Claw${batchSize > 1 ? "s" : ""}`
                  )}
                </button>
              )}
            </>
          ) : (
            <p className="text-center opacity-60">Connect wallet to mint</p>
          )}
        </div>

        {/* Gallery */}
        {mintEvents && mintEvents.length > 0 && (
          <div>
            <h3 className="font-bold text-lg mb-3">Recent Mints</h3>
            <div className="grid grid-cols-2 md:grid-cols-4 gap-3">
              {mintEvents.slice(0, 12).reverse().map((e, i) => (
                <div key={i} className="bg-base-200 rounded-xl p-3 text-center">
                  <div className="badge badge-primary mb-2">#{e.args.tokenId?.toString()}</div>
                  <div className="text-xs">
                    <Address address={e.args.to} />
                  </div>
                </div>
              ))}
            </div>
          </div>
        )}
      </div>
    </div>
  );
};

export default Home;
