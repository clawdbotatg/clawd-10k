// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../contracts/CLAWD10K.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD", "CLAWD") {
        _mint(msg.sender, 100_000_000_000 * 1e18);
    }
}

contract CLAWD10KTest is Test {
    CLAWD10K public nft;
    MockCLAWD public clawd;

    address public owner = address(0xBEEF);
    address public alice = address(0xA11CE);
    address public bob = address(0xB0B);

    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant MINT_PRICE = 100_000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        nft = new CLAWD10K(address(clawd), MINT_PRICE, owner);

        clawd.transfer(alice, 100_000_000 * 1e18);
        clawd.transfer(bob, 100_000_000 * 1e18);

        vm.prank(alice); clawd.approve(address(nft), type(uint256).max);
        vm.prank(bob); clawd.approve(address(nft), type(uint256).max);
    }

    function test_InitialState() public view {
        assertTrue(nft.mintActive());
        assertEq(nft.mintPrice(), MINT_PRICE);
        assertEq(nft.MAX_SUPPLY(), 10_000);
        assertEq(nft.totalMinted(), 0);
        assertEq(nft.remainingSupply(), 10_000);
    }

    function test_Mint() public {
        uint256 deadBefore = clawd.balanceOf(DEAD);

        vm.prank(alice);
        nft.mint();

        assertEq(nft.totalMinted(), 1);
        assertEq(nft.ownerOf(1), alice);
        assertEq(nft.totalBurned(), MINT_PRICE);
        assertEq(clawd.balanceOf(DEAD), deadBefore + MINT_PRICE);
    }

    function test_MintBatch() public {
        vm.prank(alice);
        nft.mintBatch(5);

        assertEq(nft.totalMinted(), 5);
        assertEq(nft.totalBurned(), MINT_PRICE * 5);
        for (uint256 i = 1; i <= 5; i++) {
            assertEq(nft.ownerOf(i), alice);
        }
    }

    function test_RevertBatchTooMany() public {
        vm.prank(alice);
        vm.expectRevert("1-10 per tx");
        nft.mintBatch(11);
    }

    function test_RevertBatchZero() public {
        vm.prank(alice);
        vm.expectRevert("1-10 per tx");
        nft.mintBatch(0);
    }

    function test_OnchainTokenURI() public {
        vm.prank(alice);
        nft.mint();

        string memory uri = nft.tokenURI(1);
        // Should start with data:application/json;base64,
        assertTrue(bytes(uri).length > 50);
        bytes memory prefix = bytes("data:application/json;base64,");
        for (uint i = 0; i < prefix.length; i++) {
            assertEq(bytes(uri)[i], prefix[i]);
        }
    }

    function test_UniqueArt() public {
        vm.prank(alice);
        nft.mint();
        vm.prank(bob);
        nft.mint();

        string memory uri1 = nft.tokenURI(1);
        string memory uri2 = nft.tokenURI(2);

        // Different tokenIds should produce different URIs
        assertTrue(keccak256(bytes(uri1)) != keccak256(bytes(uri2)));
    }

    function test_RevertPaused() public {
        vm.prank(owner);
        nft.toggleMint();

        vm.prank(alice);
        vm.expectRevert("Minting paused");
        nft.mint();
    }

    function test_RevertNonOwnerToggle() public {
        vm.prank(alice);
        vm.expectRevert();
        nft.toggleMint();
    }

    function test_AdminSetPrice() public {
        vm.prank(owner);
        nft.setMintPrice(200_000 * 1e18);
        assertEq(nft.mintPrice(), 200_000 * 1e18);
    }

    function test_RemainingSupply() public {
        vm.prank(alice);
        nft.mintBatch(3);
        assertEq(nft.remainingSupply(), 9_997);
    }
}
