// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/NFTSwap.sol";

contract MockERC721 {
    mapping(uint256 => address) public ownerOf;
    mapping(address => mapping(address => bool)) public isApprovedForAll;

    function mint(address to, uint256 id) external {
        ownerOf[id] = to;
    }

    function setApprovalForAll(address operator, bool approved) external {
        isApprovedForAll[msg.sender][operator] = approved;
    }

    function transferFrom(address from, address to, uint256 id) external {
        require(ownerOf[id] == from, "not owner");
        require(
            msg.sender == from || isApprovedForAll[from][msg.sender],
            "not approved"
        );
        ownerOf[id] = to;
    }
}

contract NFTSwapTest is Test {
    NFTSwap swap;

    address user = address(0x123);
    address collector = swap.COLLECTOR();

    uint256 tokenA = 1;
    uint256 tokenB = 2;

    MockERC721 mockA;
    MockERC721 mockB;

    function setUp() public {
        // Deploy mocks
        mockA = new MockERC721();
        mockB = new MockERC721();

        // Etch mock code into the hardcoded addresses
        vm.etch(address(swap.CONTRACT_A()), address(mockA).code);
        vm.etch(address(swap.CONTRACT_B()), address(mockB).code);

        swap = new NFTSwap();

        // Mint NFTs
        mockA.mint(user, tokenA);
        mockB.mint(user, tokenB);

        // Approvals
        vm.startPrank(user);
        mockA.setApprovalForAll(address(swap), true);
        mockB.setApprovalForAll(address(swap), true);
        vm.stopPrank();
    }

    function testDonate() public {
        vm.prank(user);
        swap.donate(tokenA);

        assertEq(mockA.ownerOf(tokenA), address(swap));
    }

    function testSwap() public {
        // Donate A first
        vm.prank(user);
        swap.donate(tokenA);

        // Swap
        vm.prank(user);
        swap.swap(tokenA, tokenB);

        assertEq(mockA.ownerOf(tokenA), user);
        assertEq(mockB.ownerOf(tokenB), address(swap));
    }

    function testWithdraw() public {
        // Fund contract
        vm.deal(address(swap), 0.002 ether);

        // Donate token A
        vm.prank(user);
        swap.donate(tokenA);

        uint256 collectorBalanceBefore = collector.balance;

        swap.withdraw(tokenA);

        assertEq(mockA.ownerOf(tokenA), collector);
        assertGt(collector.balance, collectorBalanceBefore);
    }
}
