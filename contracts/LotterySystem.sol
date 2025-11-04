// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract LotterySystem is Ownable, ReentrancyGuard {
    struct Lottery {
        uint256 id;
        uint256 ticketPrice;
        uint256 totalTickets;
        uint256 maxTickets;
        uint256 prizePool;
        uint256 endTime;
        bool isActive;
        address winner;
        uint256 winningTicket;
    }

    struct Ticket {
        address owner;
        uint256 ticketNumber;
        uint256 purchaseTime;
    }

    mapping(uint256 => Lottery) public lotteries;
    mapping(uint256 => mapping(uint256 => Ticket)) public tickets;
    mapping(address => uint256[]) public userTickets;
    mapping(address => uint256) public userWinnings;
    
    uint256 public lotteryCount;
    uint256 public constant PLATFORM_FEE_PERCENTAGE = 5; // 5%

    event LotteryCreated(uint256 indexed lotteryId, uint256 ticketPrice, uint256 maxTickets, uint256 duration);
    event TicketPurchased(uint256 indexed lotteryId, address indexed buyer, uint256 ticketNumber);
    event LotteryEnded(uint256 indexed lotteryId, address indexed winner, uint256 prizeAmount);
    event PrizeClaimed(address indexed winner, uint256 amount);

    constructor() Ownable(msg.sender) {}

    function createLottery(
        uint256 ticketPrice,
        uint256 maxTickets,
        uint256 duration
    ) external onlyOwner returns (uint256) {
        require(ticketPrice > 0, "Ticket price must be greater than 0");
        require(maxTickets > 0, "Max tickets must be greater than 0");
        require(duration > 0, "Duration must be greater than 0");

        lotteryCount++;
        lotteries[lotteryCount] = Lottery({
            id: lotteryCount,
            ticketPrice: ticketPrice,
            totalTickets: 0,
            maxTickets: maxTickets,
            prizePool: 0,
            endTime: block.timestamp + duration,
            isActive: true,
            winner: address(0),
            winningTicket: 0
        });

        emit LotteryCreated(lotteryCount, ticketPrice, maxTickets, duration);
        return lotteryCount;
    }

    function buyTicket(uint256 lotteryId) external payable nonReentrant {
        Lottery storage lottery = lotteries[lotteryId];
        require(lottery.isActive, "Lottery not active");
        require(block.timestamp < lottery.endTime, "Lottery ended");
        require(lottery.totalTickets < lottery.maxTickets, "Lottery full");
        require(msg.value >= lottery.ticketPrice, "Insufficient payment");

        lottery.totalTickets++;
        uint256 ticketNumber = lottery.totalTickets;
        
        tickets[lotteryId][ticketNumber] = Ticket({
            owner: msg.sender,
            ticketNumber: ticketNumber,
            purchaseTime: block.timestamp
        });

        userTickets[msg.sender].push(lotteryId);
        lottery.prizePool += lottery.ticketPrice;

        emit TicketPurchased(lotteryId, msg.sender, ticketNumber);
    }

    function endLottery(uint256 lotteryId) external onlyOwner {
        Lottery storage lottery = lotteries[lotteryId];
        require(lottery.isActive, "Lottery not active");
        require(block.timestamp >= lottery.endTime, "Lottery not ended");

        lottery.isActive = false;

        if (lottery.totalTickets > 0) {
            // Generate random winning ticket
            uint256 randomNumber = uint256(keccak256(abi.encodePacked(
                block.timestamp,
                block.difficulty,
                lottery.totalTickets
            ))) % lottery.totalTickets + 1;

            lottery.winningTicket = randomNumber;
            lottery.winner = tickets[lotteryId][randomNumber].owner;

            // Calculate prize (minus platform fee)
            uint256 platformFee = (lottery.prizePool * PLATFORM_FEE_PERCENTAGE) / 100;
            uint256 prizeAmount = lottery.prizePool - platformFee;

            userWinnings[lottery.winner] += prizeAmount;

            emit LotteryEnded(lotteryId, lottery.winner, prizeAmount);
        }
    }

    function claimPrize() external nonReentrant {
        require(userWinnings[msg.sender] > 0, "No winnings to claim");
        
        uint256 amount = userWinnings[msg.sender];
        userWinnings[msg.sender] = 0;
        
        payable(msg.sender).transfer(amount);
        emit PrizeClaimed(msg.sender, amount);
    }

    function getLottery(uint256 lotteryId) external view returns (
        uint256 id,
        uint256 ticketPrice,
        uint256 totalTickets,
        uint256 maxTickets,
        uint256 prizePool,
        uint256 endTime,
        bool isActive,
        address winner,
        uint256 winningTicket
    ) {
        Lottery storage lottery = lotteries[lotteryId];
        return (
            lottery.id,
            lottery.ticketPrice,
            lottery.totalTickets,
            lottery.maxTickets,
            lottery.prizePool,
            lottery.endTime,
            lottery.isActive,
            lottery.winner,
            lottery.winningTicket
        );
    }

    function getTicket(uint256 lotteryId, uint256 ticketNumber) external view returns (
        address owner,
        uint256 ticketNum,
        uint256 purchaseTime
    ) {
        Ticket storage ticket = tickets[lotteryId][ticketNumber];
        return (
            ticket.owner,
            ticket.ticketNumber,
            ticket.purchaseTime
        );
    }

    function getUserTickets(address user) external view returns (uint256[] memory) {
        return userTickets[user];
    }

    function getTotalLotteries() external view returns (uint256) {
        return lotteryCount;
    }

    function withdrawPlatformFees() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }
}
