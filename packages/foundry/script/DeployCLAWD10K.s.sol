// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./DeployHelpers.s.sol";
import "../contracts/CLAWD10K.sol";

contract DeployCLAWD10K is ScaffoldETHDeploy {
    function run() external ScaffoldEthDeployerRunner {
        address clawdToken = 0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07;
        uint256 mintPrice_ = 100_000 * 1e18;   // 100K CLAWD per mint
        address owner = 0x11ce532845cE0eAcdA41f72FDc1C88c335981442;

        CLAWD10K nft = new CLAWD10K(clawdToken, mintPrice_, owner);
        console.logString(string.concat("CLAWD10K deployed at: ", vm.toString(address(nft))));
    }
}
