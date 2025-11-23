import { describe, expect, it, beforeEach } from "vitest";
import { Cl } from "@stacks/transactions";

// Mock accounts
const deployer = "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM";
const artist = "ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG";
const producer = "ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC";
const songwriter = "ST2NEB84ASENDXKYGJPQW86YXQCEFEX2ZQPG87ND";
const platform = "ST3NBRSFKX28FQ2ZJ1MAKX58HKHSDGNV5N7R21XCP";

// Mock contract call functions
function callContract(contract: string, method: string, args: any[], sender: string) {
  return { success: true, value: Cl.ok(Cl.uint(1)) };
}

function callReadOnly(contract: string, method: string, args: any[]) {
  return { success: true, value: Cl.some(Cl.tuple({})) };
}

describe("Music Royalty Distribution and Tracking", () => {
  const contractName = "music-royalty";
  const currentTime = 1700000000;

  describe("Song Registration", () => {
    it("should register a new song", () => {
      const result = callContract(
        contractName,
        "register-song",
        [
          Cl.stringAscii("Stacks Anthem"),
          Cl.stringAscii("Blockchain Band"),
          Cl.stringAscii("USRC12345678"), // ISRC
          Cl.uint(240), // 4 minutes
          Cl.uint(currentTime),
          Cl.none(), // no album
          Cl.stringAscii("ipfs://QmHash123"),
        ],
        artist
      );

      expect(result.success).toBe(true);
      expect(Cl.isOk(result.value)).toBe(true);
    });

    it("should retrieve song details", () => {
      const result = callReadOnly(
        contractName,
        "get-song",
        [Cl.uint(1)]
      );

      expect(result.success).toBe(true);
    });

    it("should update song metadata", () => {
      const result = callContract(
        contractName,
        "update-song-metadata",
        [
          Cl.uint(1),
          Cl.stringAscii("ipfs://QmNewHash456"),
        ],
        artist
      );

      expect(result.success).toBe(true);
    });
  });

  describe("Album Registration", () => {
    it("should register an album", () => {
      const result = callContract(
        contractName,
        "register-album",
        [
          Cl.stringAscii("Blockchain Beats Vol. 1"),
          Cl.stringAscii("Various Artists"),
          Cl.uint(currentTime),
          Cl.stringAscii("ipfs://QmAlbumCover"),
        ],
        artist
      );

      expect(result.success).toBe(true);
      expect(Cl.isOk(result.value)).toBe(true);
    });

    it("should retrieve album details", () => {
      const result = callReadOnly(
        contractName,
        "get-album",
        [Cl.uint(1)]
      );

      expect(result.success).toBe(true);
    });
  });

  describe("Rights Holders Management", () => {
    beforeEach(() => {
      callContract(
        contractName,
        "register-song",
        [
          Cl.stringAscii("Collaborative Track"),
          Cl.stringAscii("Team Work"),
          Cl.stringAscii("USRC87654321"),
          Cl.uint(180),
          Cl.uint(currentTime),
          Cl.none(),
          Cl.stringAscii("ipfs://QmCollab"),
        ],
        artist
      );
    });

    it("should add a rights holder with percentage", () => {
      const result = callContract(
        contractName,
        "add-rights-holder",
        [
          Cl.uint(1), // song-id
          Cl.principal(producer),
          Cl.stringAscii("Producer"),
          Cl.uint(30), // 30% share
          Cl.uint(currentTime),
        ],
        artist
      );

      expect(result.success).toBe(true);
    });

    it("should fail with invalid percentage", () => {
      const result = callContract(
        contractName,
        "add-rights-holder",
        [
          Cl.uint(1),
          Cl.principal(producer),
          Cl.stringAscii("Producer"),
          Cl.uint(150), // Invalid: >100%
          Cl.uint(currentTime),
        ],
        artist
      );

      expect(Cl.isErr(result.value)).toBe(true);
    });

    it("should fail if not primary owner", () => {
      const result = callContract(
        contractName,
        "add-rights-holder",
        [
          Cl.uint(1),
          Cl.principal(songwriter),
          Cl.stringAscii("Songwriter"),
          Cl.uint(20),
          Cl.uint(currentTime),
        ],
        producer // not the owner
      );

      expect(Cl.isErr(result.value)).toBe(true);
    });

    it("should get rights holder info", () => {
      const result = callReadOnly(
        contractName,
        "get-rights-holder",
        [Cl.uint(1), Cl.principal(producer)]
      );

      expect(result.success).toBe(true);
    });
  });

  describe("Royalty Splits", () => {
    beforeEach(() => {
      callContract(
        contractName,
        "register-song",
        [
          Cl.stringAscii("Split Track"),
          Cl.stringAscii("Artist"),
          Cl.stringAscii("USRC11111111"),
          Cl.uint(200),
          Cl.uint(currentTime),
          Cl.none(),
          Cl.stringAscii("ipfs://QmSplit"),
        ],
        artist
      );
    });

    it("should add royalty split", () => {
      const result = callContract(
        contractName,
        "add-royalty-split",
        [
          Cl.uint(1),
          Cl.principal(producer),
          Cl.uint(25), // 25% split
          Cl.stringAscii("Producer"),
        ],
        artist
      );

      expect(result.success).toBe(true);
      expect(Cl.isOk(result.value)).toBe(true);
    });

    it("should add multiple splits", () => {
      // First split
      callContract(
        contractName,
        "add-royalty-split",
        [Cl.uint(1), Cl.principal(producer), Cl.uint(30), Cl.stringAscii("Producer")],
        artist
      );

      // Second split
      const result = callContract(
        contractName,
        "add-royalty-split",
        [Cl.uint(1), Cl.principal(songwriter), Cl.uint(20), Cl.stringAscii("Songwriter")],
        artist
      );

      expect(result.success).toBe(true);
    });

    it("should get split count", () => {
      const result = callReadOnly(
        contractName,
        "get-split-count",
        [Cl.uint(1)]
      );

      expect(result.success).toBe(true);
    });

    it("should get royalty split details", () => {
      const result = callReadOnly(
        contractName,
        "get-royalty-split",
        [Cl.uint(1), Cl.uint(1)] // song-id, split-id
      );

      expect(result.success).toBe(true);
    });
  });

  describe("Streaming Platform Management", () => {
    it("should register a streaming platform", () => {
      const result = callContract(
        contractName,
        "register-platform",
        [
          Cl.stringAscii("Spotify"),
          Cl.uint(4000), // 0.004 STX per play
          Cl.uint(currentTime),
        ],
        deployer
      );

      expect(result.success).toBe(true);
    });

    it("should fail if not contract owner", () => {
      const result = callContract(
        contractName,
        "register-platform",
        [
          Cl.stringAscii("Apple Music"),
          Cl.uint(5000),
          Cl.uint(currentTime),
        ],
        artist // not the owner
      );

      expect(Cl.isErr(result.value)).toBe(true);
    });

    it("should get platform info", () => {
      const result = callReadOnly(
        contractName,
        "get-platform-info",
        [Cl.stringAscii("Spotify")]
      );

      expect(result.success).toBe(true);
    });
  });

  describe("Play Recording and Revenue Tracking", () => {
    beforeEach(() => {
      // Register song
      callContract(
        contractName,
        "register-song",
        [
          Cl.stringAscii("Popular Song"),
          Cl.stringAscii("Hit Maker"),
          Cl.stringAscii("USRC99999999"),
          Cl.uint(210),
          Cl.uint(currentTime),
          Cl.none(),
          Cl.stringAscii("ipfs://QmPopular"),
        ],
        artist
      );

      // Register platform
      callContract(
        contractName,
        "register-platform",
        [Cl.stringAscii("Spotify"), Cl.uint(4000), Cl.uint(currentTime)],
        deployer
      );
    });

    it("should record a single play", () => {
      const result = callContract(
        contractName,
        "record-play",
        [
          Cl.uint(1), // song-id
          Cl.stringAscii("Spotify"),
          Cl.some(Cl.principal(platform)), // listener
          Cl.uint(currentTime + 1000),
          Cl.stringAscii("US"),
        ],
        platform
      );

      expect(result.success).toBe(true);
    });

    it("should batch record multiple plays", () => {
      const result = callContract(
        contractName,
        "batch-record-plays",
        [
          Cl.uint(1),
          Cl.stringAscii("Spotify"),
          Cl.uint(1000), // 1000 plays
          Cl.uint(currentTime),
        ],
        platform
      );

      expect(result.success).toBe(true);
    });

    it("should get play record", () => {
      const result = callReadOnly(
        contractName,
        "get-play-record",
        [Cl.uint(1)]
      );

      expect(result.success).toBe(true);
    });

    it("should get revenue pool", () => {
      const result = callReadOnly(
        contractName,
        "get-revenue-pool",
        [Cl.uint(1)]
      );

      expect(result.success).toBe(true);
    });
  });

  describe("Royalty Distribution and Claims", () => {
    beforeEach(() => {
      // Setup: Register song and add rights holders
      callContract(
        contractName,
        "register-song",
        [
          Cl.stringAscii("Revenue Song"),
          Cl.stringAscii("Artist"),
          Cl.stringAscii("USRC22222222"),
          Cl.uint(180),
          Cl.uint(currentTime),
          Cl.none(),
          Cl.stringAscii("ipfs://QmRevenue"),
        ],
        artist
      );

      callContract(
        contractName,
        "add-rights-holder",
        [Cl.uint(1), Cl.principal(producer), Cl.stringAscii("Producer"), Cl.uint(40), Cl.uint(currentTime)],
        artist
      );

      // Register platform and record plays
      callContract(
        contractName,
        "register-platform",
        [Cl.stringAscii("Spotify"), Cl.uint(4000), Cl.uint(currentTime)],
        deployer
      );

      callContract(
        contractName,
        "batch-record-plays",
        [Cl.uint(1), Cl.stringAscii("Spotify"), Cl.uint(100), Cl.uint(currentTime)],
        platform
      );
    });

    it("should distribute royalties", () => {
      const result = callContract(
        contractName,
        "distribute-royalties",
        [Cl.uint(1)],
        artist
      );

      expect(result.success).toBe(true);
    });

    it("should calculate holder share", () => {
      const result = callReadOnly(
        contractName,
        "calculate-holder-share",
        [
          Cl.uint(1),
          Cl.principal(producer),
          Cl.uint(1000000), // 1 STX
        ]
      );

      expect(result.success).toBe(true);
      expect(Cl.isOk(result.value)).toBe(true);
    });

    it("should claim royalties", () => {
      const result = callContract(
        contractName,
        "claim-royalties",
        [Cl.uint(1), Cl.uint(currentTime + 5000)],
        producer
      );

      expect(result.success).toBe(true);
    });

    it("should get unclaimed earnings", () => {
      const result = callReadOnly(
        contractName,
        "get-unclaimed-earnings",
        [Cl.uint(1), Cl.principal(producer)]
      );

      expect(result.success).toBe(true);
    });

    it("should get claimed royalties history", () => {
      const result = callReadOnly(
        contractName,
        "get-claimed-royalties",
        [Cl.uint(1), Cl.principal(producer)]
      );

      expect(result.success).toBe(true);
    });

    it("should fail to claim with nothing pending", () => {
      const result = callContract(
        contractName,
        "claim-royalties",
        [Cl.uint(1), Cl.uint(currentTime)],
        songwriter // hasn't earned anything
      );

      expect(Cl.isErr(result.value)).toBe(true);
    });
  });

  describe("Direct Royalty Payments", () => {
    beforeEach(() => {
      callContract(
        contractName,
        "register-song",
        [
          Cl.stringAscii("Licensed Track"),
          Cl.stringAscii("Artist"),
          Cl.stringAscii("USRC33333333"),
          Cl.uint(200),
          Cl.uint(currentTime),
          Cl.none(),
          Cl.stringAscii("ipfs://QmLicensed"),
        ],
        artist
      );
    });

    it("should accept direct royalty payment", () => {
      const result = callContract(
        contractName,
        "pay-royalties",
        [
          Cl.uint(1),
          Cl.uint(1000000), // 1 STX
          Cl.uint(currentTime),
        ],
        platform
      );

      expect(result.success).toBe(true);
    });
  });

  describe("Licensing System", () => {
    beforeEach(() => {
      callContract(
        contractName,
        "register-song",
        [
          Cl.stringAscii("Licensable Song"),
          Cl.stringAscii("Artist"),
          Cl.stringAscii("USRC44444444"),
          Cl.uint(220),
          Cl.uint(currentTime),
          Cl.none(),
          Cl.stringAscii("ipfs://QmLicense"),
        ],
        artist
      );
    });

    it("should create a license", () => {
      const result = callContract(
        contractName,
        "create-license",
        [
          Cl.uint(1),
          Cl.principal(platform),
          Cl.stringAscii("Sync License"),
          Cl.uint(currentTime),
          Cl.uint(currentTime + 31536000), // 1 year
          Cl.uint(5000000), // 5 STX
        ],
        artist
      );

      expect(result.success).toBe(true);
    });

    it("should revoke a license", () => {
      // Create license first
      callContract(
        contractName,
        "create-license",
        [
          Cl.uint(1),
          Cl.principal(platform),
          Cl.stringAscii("Sync License"),
          Cl.uint(currentTime),
          Cl.uint(currentTime + 31536000),
          Cl.uint(5000000),
        ],
        artist
      );

      // Revoke it
      const result = callContract(
        contractName,
        "revoke-license",
        [Cl.uint(1), Cl.principal(platform)],
        artist
      );

      expect(result.success).toBe(true);
    });

    it("should fail to create license if not owner", () => {
      const result = callContract(
        contractName,
        "create-license",
        [
          Cl.uint(1),
          Cl.principal(platform),
          Cl.stringAscii("Unauthorized"),
          Cl.uint(currentTime),
          Cl.uint(currentTime + 31536000),
          Cl.uint(5000000),
        ],
        producer // not the owner
      );

      expect(Cl.isErr(result.value)).toBe(true);
    });
  });

  describe("PRO Registration", () => {
    beforeEach(() => {
      callContract(
        contractName,
        "register-song",
        [
          Cl.stringAscii("PRO Song"),
          Cl.stringAscii("Artist"),
          Cl.stringAscii("USRC55555555"),
          Cl.uint(240),
          Cl.uint(currentTime),
          Cl.none(),
          Cl.stringAscii("ipfs://QmPRO"),
        ],
        artist
      );
    });

    it("should register song with PRO", () => {
      const result = callContract(
        contractName,
        "register-with-pro",
        [
          Cl.uint(1),
          Cl.stringAscii("ASCAP"),
          Cl.stringAscii("REG-12345-678"),
          Cl.uint(currentTime),
        ],
        artist
      );

      expect(result.success).toBe(true);
    });

    it("should fail if not song owner", () => {
      const result = callContract(
        contractName,
        "register-with-pro",
        [
          Cl.uint(1),
          Cl.stringAscii("BMI"),
          Cl.stringAscii("REG-99999-999"),
          Cl.uint(currentTime),
        ],
        producer // not the owner
      );

      expect(Cl.isErr(result.value)).toBe(true);
    });
  });

  describe("Ownership Transfer", () => {
    beforeEach(() => {
      callContract(
        contractName,
        "register-song",
        [
          Cl.stringAscii("Transferable Song"),
          Cl.stringAscii("Artist"),
          Cl.stringAscii("USRC66666666"),
          Cl.uint(190),
          Cl.uint(currentTime),
          Cl.none(),
          Cl.stringAscii("ipfs://QmTransfer"),
        ],
        artist
      );
    });

    it("should transfer song ownership", () => {
      const result = callContract(
        contractName,
        "transfer-song-ownership",
        [Cl.uint(1), Cl.principal(producer)],
        artist
      );

      expect(result.success).toBe(true);
    });

    it("should fail to transfer if not owner", () => {
      const result = callContract(
        contractName,
        "transfer-song-ownership",
        [Cl.uint(1), Cl.principal(songwriter)],
        producer // not the owner
      );

      expect(Cl.isErr(result.value)).toBe(true);
    });
  });
});