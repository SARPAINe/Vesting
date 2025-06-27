include .env
.PHONY: build deployBJITCoinInSepolia deployVestingInSepolia deployVestingInMainnet testSepolia testLocal testMainnet testCoverageSepolia testCoverageLocal slither

build:; forge build

deployBJITCoinInSepolia:
	@echo "Deploying BJITCoin contract..."
	@forge script script/DeployBJITCoin.s.sol --optimizer-runs 200 --broadcast --verify --rpc-url $(SEPOLIA_RPC_URL) --account metamask1

deployVestingInSepolia:
	@echo "Deploying Vesting contract..."
	@forge script script/DeployTeamVesting.s.sol --optimizer-runs 200 --broadcast --verify --rpc-url $(SEPOLIA_RPC_URL) --account metamask1

deployVestingInMainnet:
	@echo "Deploying Vesting contract in Mainnet..."
	@forge script script/DeployTeamVesting.s.sol --optimizer-runs 200 --broadcast --verify --rpc-url $(MAINNET_RPC_URL) --account mainnet1

testSepolia:
	@echo "Running tests in Sepolia..."
	@forge test --fork-url $(SEPOLIA_RPC_URL)

testLocal:
	@echo "Running tests in local fork..."
	@forge test

testMainnet:
	@echo "Running tests in Mainnet fork..."
	@forge test --fork-url $(MAINNET_RPC_URL)

testCoverageSepolia:
	@echo "Running coverage tests in Sepolia..."
	@forge coverage --fork-url $(SEPOLIA_RPC_URL)

testCoverageLocal:
	@echo "Running coverage tests in local fork..."
	@forge coverage

slither:
	@echo "Running Slither analysis..."
	@forge flatten src/TeamVestingWallet.sol > Flatten.sol
	@slither Flatten.sol

gasReport:
	@echo "Generating gas report..."
	@forge test --gas-report --fork-url $(SEPOLIA_RPC_URL)

