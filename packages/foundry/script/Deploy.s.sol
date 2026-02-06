//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./DeployHelpers.s.sol";
import { DeployCLAWD10K } from "./DeployCLAWD10K.s.sol";

contract DeployScript is ScaffoldETHDeploy {
  function run() external {
    DeployCLAWD10K deploy10K = new DeployCLAWD10K();
    deploy10K.run();
  }
}
