// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Strings.sol";
import "@openzeppelin/contracts/utils/Base64.sol";

/**
 * @title CLAWD10K
 * @notice 10,000 generative onchain SVG NFTs priced in $CLAWD.
 *         100K CLAWD burned per mint. Art stored fully onchain.
 *         Each NFT gets a unique color palette based on tokenId hash.
 */
contract CLAWD10K is ERC721, Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;
    using Strings for uint256;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    uint256 public mintPrice;      // CLAWD per mint (burned)
    uint256 public constant MAX_SUPPLY = 10_000;
    uint256 public totalMinted;
    uint256 public totalBurned;
    bool public mintActive;

    event Minted(address indexed to, uint256 indexed tokenId, uint256 clawdBurned);
    event MintToggled(bool active);
    event PriceUpdated(uint256 newPrice);

    constructor(
        address _clawd,
        uint256 _mintPrice,
        address _owner
    ) ERC721("CLAWD 10K", "C10K") Ownable(_owner) {
        clawd = IERC20(_clawd);
        mintPrice = _mintPrice;
        mintActive = true;
    }

    // ── Mint ────────────────────────────────────────────────────
    function mint() external nonReentrant {
        require(mintActive, "Minting paused");
        require(totalMinted < MAX_SUPPLY, "Sold out");

        // Burn CLAWD
        clawd.safeTransferFrom(msg.sender, DEAD, mintPrice);
        totalBurned += mintPrice;

        totalMinted++;
        uint256 tokenId = totalMinted;
        _safeMint(msg.sender, tokenId);

        emit Minted(msg.sender, tokenId, mintPrice);
    }

    // ── Batch Mint (up to 10) ───────────────────────────────────
    function mintBatch(uint256 count) external nonReentrant {
        require(mintActive, "Minting paused");
        require(count > 0 && count <= 10, "1-10 per tx");
        require(totalMinted + count <= MAX_SUPPLY, "Exceeds supply");

        uint256 totalCost = mintPrice * count;
        clawd.safeTransferFrom(msg.sender, DEAD, totalCost);
        totalBurned += totalCost;

        for (uint256 i = 0; i < count; i++) {
            totalMinted++;
            _safeMint(msg.sender, totalMinted);
            emit Minted(msg.sender, totalMinted, mintPrice);
        }
    }

    // ── Onchain SVG Art ─────────────────────────────────────────
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);
        string memory svg = _buildSvg(tokenId);
        string memory json = _buildJson(tokenId, svg);
        return string(abi.encodePacked("data:application/json;base64,", Base64.encode(bytes(json))));
    }

    function _buildSvg(uint256 tokenId) internal pure returns (string memory) {
        bytes32 seed = keccak256(abi.encodePacked(tokenId));
        string memory bg = _color(seed, 0);
        string memory primary = _color(seed, 3);
        string memory accent = _color(seed, 6);
        string memory glow = _color(seed, 9);
        uint8 shape = uint8(seed[12]) % 4;
        uint8 eyes = uint8(seed[13]) % 3;
        uint8 pattern = uint8(seed[14]) % 4;

        string memory idLabel = string(abi.encodePacked(
            '<text x="200" y="380" text-anchor="middle" font-size="14" fill="#', accent,
            '" font-family="monospace">#', tokenId.toString(), '</text>'
        ));

        return string(abi.encodePacked(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400">',
            '<rect width="400" height="400" fill="#', bg, '"/>',
            _renderPattern(pattern, accent),
            _renderClaw(shape, primary, glow),
            _renderEyes(eyes, accent),
            idLabel,
            '</svg>'
        ));
    }

    function _buildJson(uint256 tokenId, string memory svg) internal pure returns (string memory) {
        bytes32 seed = keccak256(abi.encodePacked(tokenId));
        uint8 shape = uint8(seed[12]) % 4;
        uint8 eyes = uint8(seed[13]) % 3;
        uint8 pattern = uint8(seed[14]) % 4;

        string memory attrs = string(abi.encodePacked(
            '"attributes":[',
            '{"trait_type":"Shape","value":"', _shapeName(shape), '"},',
            '{"trait_type":"Eyes","value":"', _eyeName(eyes), '"},',
            '{"trait_type":"Pattern","value":"', _patternName(pattern), '"}]'
        ));

        return string(abi.encodePacked(
            '{"name":"CLAWD #', tokenId.toString(),
            '","description":"Onchain generative claw. 100% SVG. Minted by burning CLAWD.",',
            '"image":"data:image/svg+xml;base64,', Base64.encode(bytes(svg)), '",',
            attrs, '}'
        ));
    }

    // ── Internal SVG helpers ────────────────────────────────────
    function _color(bytes32 seed, uint8 offset) internal pure returns (string memory) {
        bytes memory hexChars = "0123456789abcdef";
        bytes memory c = new bytes(6);
        for (uint8 i = 0; i < 3; i++) {
            uint8 val = uint8(seed[offset + i]);
            c[i*2] = hexChars[val >> 4];
            c[i*2+1] = hexChars[val & 0x0f];
        }
        return string(c);
    }

    function _renderClaw(uint8 shape, string memory primary, string memory glow) internal pure returns (string memory) {
        string memory filter = string(abi.encodePacked(
            '<defs><filter id="g"><feGaussianBlur stdDeviation="4"/></filter></defs>',
            '<circle cx="200" cy="200" r="80" fill="#', glow, '" opacity="0.3" filter="url(#g)"/>'
        ));

        if (shape == 0) {
            // Classic pincer
            return string(abi.encodePacked(filter,
                '<path d="M140 240 Q140 140 200 120 Q260 140 260 240 Q230 220 200 230 Q170 220 140 240Z" fill="#', primary, '"/>',
                '<path d="M160 240 Q120 200 100 160 Q130 170 160 200Z" fill="#', primary, '"/>',
                '<path d="M240 240 Q280 200 300 160 Q270 170 240 200Z" fill="#', primary, '"/>'
            ));
        } else if (shape == 1) {
            // Round claw
            return string(abi.encodePacked(filter,
                '<ellipse cx="200" cy="200" rx="90" ry="70" fill="#', primary, '"/>',
                '<circle cx="150" cy="170" r="35" fill="#', primary, '"/>',
                '<circle cx="250" cy="170" r="35" fill="#', primary, '"/>'
            ));
        } else if (shape == 2) {
            // Angular claw
            return string(abi.encodePacked(filter,
                '<polygon points="200,120 260,180 260,260 200,240 140,260 140,180" fill="#', primary, '"/>',
                '<polygon points="140,180 100,140 120,180" fill="#', primary, '"/>',
                '<polygon points="260,180 300,140 280,180" fill="#', primary, '"/>'
            ));
        } else {
            // Star claw
            return string(abi.encodePacked(filter,
                '<polygon points="200,110 220,170 280,170 230,210 250,270 200,235 150,270 170,210 120,170 180,170" fill="#', primary, '"/>'
            ));
        }
    }

    function _renderEyes(uint8 style, string memory accent) internal pure returns (string memory) {
        if (style == 0) {
            // Dot eyes
            return string(abi.encodePacked(
                '<circle cx="180" cy="190" r="8" fill="#', accent, '"/>',
                '<circle cx="220" cy="190" r="8" fill="#', accent, '"/>'
            ));
        } else if (style == 1) {
            // Line eyes
            return string(abi.encodePacked(
                '<line x1="170" y1="190" x2="190" y2="190" stroke="#', accent, '" stroke-width="4"/>',
                '<line x1="210" y1="190" x2="230" y2="190" stroke="#', accent, '" stroke-width="4"/>'
            ));
        } else {
            // X eyes
            return string(abi.encodePacked(
                '<line x1="174" y1="184" x2="186" y2="196" stroke="#', accent, '" stroke-width="3"/>',
                '<line x1="186" y1="184" x2="174" y2="196" stroke="#', accent, '" stroke-width="3"/>',
                '<line x1="214" y1="184" x2="226" y2="196" stroke="#', accent, '" stroke-width="3"/>',
                '<line x1="226" y1="184" x2="214" y2="196" stroke="#', accent, '" stroke-width="3"/>'
            ));
        }
    }

    function _renderPattern(uint8 pattern, string memory accent) internal pure returns (string memory) {
        if (pattern == 0) return ""; // none
        if (pattern == 1) {
            // Grid
            return string(abi.encodePacked(
                '<line x1="0" y1="100" x2="400" y2="100" stroke="#', accent, '" stroke-width="0.5" opacity="0.2"/>',
                '<line x1="0" y1="200" x2="400" y2="200" stroke="#', accent, '" stroke-width="0.5" opacity="0.2"/>',
                '<line x1="0" y1="300" x2="400" y2="300" stroke="#', accent, '" stroke-width="0.5" opacity="0.2"/>',
                '<line x1="100" y1="0" x2="100" y2="400" stroke="#', accent, '" stroke-width="0.5" opacity="0.2"/>',
                '<line x1="200" y1="0" x2="200" y2="400" stroke="#', accent, '" stroke-width="0.5" opacity="0.2"/>',
                '<line x1="300" y1="0" x2="300" y2="400" stroke="#', accent, '" stroke-width="0.5" opacity="0.2"/>'
            ));
        }
        if (pattern == 2) {
            // Circles
            return string(abi.encodePacked(
                '<circle cx="200" cy="200" r="150" fill="none" stroke="#', accent, '" stroke-width="0.5" opacity="0.15"/>',
                '<circle cx="200" cy="200" r="120" fill="none" stroke="#', accent, '" stroke-width="0.5" opacity="0.15"/>',
                '<circle cx="200" cy="200" r="180" fill="none" stroke="#', accent, '" stroke-width="0.5" opacity="0.15"/>'
            ));
        }
        // Diagonal
        return string(abi.encodePacked(
            '<line x1="0" y1="0" x2="400" y2="400" stroke="#', accent, '" stroke-width="0.5" opacity="0.15"/>',
            '<line x1="400" y1="0" x2="0" y2="400" stroke="#', accent, '" stroke-width="0.5" opacity="0.15"/>',
            '<line x1="200" y1="0" x2="400" y2="200" stroke="#', accent, '" stroke-width="0.5" opacity="0.15"/>',
            '<line x1="0" y1="200" x2="200" y2="400" stroke="#', accent, '" stroke-width="0.5" opacity="0.15"/>'
        ));
    }

    function _shapeName(uint8 s) internal pure returns (string memory) {
        if (s == 0) return "Pincer";
        if (s == 1) return "Round";
        if (s == 2) return "Angular";
        return "Star";
    }

    function _eyeName(uint8 e) internal pure returns (string memory) {
        if (e == 0) return "Dots";
        if (e == 1) return "Lines";
        return "Xs";
    }

    function _patternName(uint8 p) internal pure returns (string memory) {
        if (p == 0) return "None";
        if (p == 1) return "Grid";
        if (p == 2) return "Circles";
        return "Diagonal";
    }

    // ── Views ───────────────────────────────────────────────────
    function remainingSupply() external view returns (uint256) {
        return MAX_SUPPLY - totalMinted;
    }

    // ── Admin ───────────────────────────────────────────────────
    function toggleMint() external onlyOwner {
        mintActive = !mintActive;
        emit MintToggled(mintActive);
    }

    function setMintPrice(uint256 _newPrice) external onlyOwner {
        require(_newPrice > 0, "Price > 0");
        mintPrice = _newPrice;
        emit PriceUpdated(_newPrice);
    }
}
