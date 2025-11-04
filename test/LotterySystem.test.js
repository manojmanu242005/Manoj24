const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("LotterySystem", function () {
  let lotterySystem;
  let owner;
  let addr1;
  let addr2;

  beforeEach(async function () {
    [owner, addr1, addr2] = await ethers.getSigners();
    
    const LotterySystem = await ethers.getContractFactory("LotterySystem");
    lotterySystem = await LotterySystem.deploy();
    await lotterySystem.deployed();
  });

  describe("Deployment", function () {
    it("Should set the right owner", async function () {
      expect(await lotterySystem.owner()).to.equal(owner.address);
    });
  });

  describe("Lottery Creation", function () {
    it("Should allow owner to create lottery", async function () {
      await lotterySystem.createLottery(ethers.utils.parseEther("0.1"), 100, 86400); // 1 day
      
      const lottery = await lotterySystem.getLottery(1);
      expect(lottery.ticketPrice).to.equal(ethers.utils.parseEther("0.1"));
      expect(lottery.maxTickets).to.equal(100);
      expect(lottery.isActive).to.be.true;
    });

    it("Should not allow non-owner to create lottery", async function () {
      await expect(
        lotterySystem.connect(addr1).createLottery(ethers.utils.parseEther("0.1"), 100, 86400)
      ).to.be.revertedWith("Ownable: caller is not the owner");
    });
  });

  describe("Ticket Purchase", function () {
    beforeEach(async function () {
      await lotterySystem.createLottery(ethers.utils.parseEther("0.1"), 100, 86400);
    });

    it("Should allow users to buy tickets", async function () {
      await lotterySystem.connect(addr1).buyTicket(1, { value: ethers.utils.parseEther("0.1") });
      
      const ticket = await lotterySystem.getTicket(1, 1);
      expect(ticket.owner).to.equal(addr1.address);
      expect(ticket.ticketNumber).to.equal(1);
    });

    it("Should not allow buying tickets with insufficient payment", async function () {
      await expect(
        lotterySystem.connect(addr1).buyTicket(1, { value: ethers.utils.parseEther("0.05") })
      ).to.be.revertedWith("Insufficient payment");
    });
  });
});
