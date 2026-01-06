// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721} from "solady/src/tokens/ERC721.sol";
import {SafeTransferLib} from "solady/src/utils/SafeTransferLib.sol";
import {ReentrancyGuardTransient} from "solady/src/utils/ReentrancyGuardTransient.sol";

contract NFTSwap is ReentrancyGuardTransient {
    using SafeTransferLib for address;

    ERC721 public constant CONTRACT_A =
        ERC721(0x7533E410Ed2780807488B0068399788b2932B4e1); // OG/Founder NFT contract
    ERC721 public constant CONTRACT_B =
        ERC721(0xF93A86D2678E925B97F19A3c848681DfF4Fa5403); // alt NFT contract
    address public constant COLLECTOR =
        0xbEC9C3d164E2E8C640dc8efC330E92bafA6e7b07;

    function donate(uint tokenId) external nonReentrant {
        // @notice Do not donate except you don't mind lossing it!
        CONTRACT_A.transferFrom(msg.sender, address(this), tokenId);
    }

    function swap(uint256 tokenA, uint256 tokenB) external nonReentrant {
        CONTRACT_B.transferFrom(msg.sender, address(this), tokenB);
        CONTRACT_A.transferFrom(address(this), msg.sender, tokenA);
    }

    function withdraw(uint tokenId) external payable nonReentrant {
        // @notice Pay to call; grifers beware!
        require(address(this).balance >= 0.001 ether);
        COLLECTOR.safeTransferETH(address(this).balance);

        // Check for CONTRACT_A using staticcall to avoid revert if token not minted
        (bool success, bytes memory data) = address(CONTRACT_A).staticcall(
            abi.encodeWithSelector(ERC721.ownerOf.selector, tokenId)
        );

        ERC721 nft = (success && abi.decode(data, (address)) == address(this))
            ? CONTRACT_A
            : CONTRACT_B;
        nft.transferFrom(address(this), COLLECTOR, tokenId);
    }
}
