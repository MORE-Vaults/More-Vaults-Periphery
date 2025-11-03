   // SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {CREATE3} from "@solady/src/utils/CREATE3.sol";

import {IMoreVaultsRegistry} from "lib/More-Vaults-Core/src/interfaces/IMoreVaultsRegistry.sol";
import {IVaultsFactory} from "lib/More-Vaults-Core/src/interfaces/IVaultsFactory.sol";

// Facets + Interfaces
import {IMultiRewardsFacet} from "src/interfaces/facets/IMultiRewardsFacet.sol";
import {MultiRewardsFacet} from "src/facets/MultiRewardsFacet.sol";

import {IMoreLeverageFacet} from "src/interfaces/facets/IMoreLeverageFacet.sol";
import {MoreLeverageFacet} from "src/facets/MoreLeverageFacet.sol";

import {IAaveV3Facet} from "src/interfaces/facets/IAaveV3Facet.sol";
import {AaveV3Facet} from "src/facets/AaveV3Facet.sol";

import {ICurveFacet} from "src/interfaces/facets/ICurveFacet.sol";
import {CurveFacet} from "src/facets/CurveFacet.sol";

import {ICurveLiquidityGaugeV6Facet} from "src/interfaces/facets/ICurveLiquidityGaugeV6Facet.sol";
import {CurveLiquidityGaugeV6Facet} from "src/facets/CurveLiquidityGaugeV6Facet.sol";

import {IUniswapV3Facet} from "src/interfaces/facets/IUniswapV3Facet.sol";
import {UniswapV3Facet} from "src/facets/UniswapV3Facet.sol";

import {DeployVaultConfig, IDiamondCut} from "./config/DeployVaultConfig.s.sol";

/**
 * @title DeployVaultWithCoreFacets
 * @notice Deployment script for deploying a vault
 * 
 * @dev Usage:
 *      forge script scripts/DeployVaultWithCoreFacets.s.sol:DeployVaultWithCoreFacets --chain-id {CHAIN_ID} \
 *        --rpc-url {RPC_URL} -vv --slow --broadcast --verify
 *      ethereum mainnet deployment script
 *      forge script scripts/DeployVaultWithCoreFacets.s.sol:DeployVaultWithCoreFacets --chain-id 1 --rpc-url $ETH_MAINNET_RPC_URL -vv --slow --broadcast --verify --verifier etherscan --etherscan-api-key $ETHERSCAN_API_KEY
 *      arbitrum deployment script
 *      forge script scripts/DeployVaultWithCoreFacets.s.sol:DeployVaultWithCoreFacets --chain-id 42161 --rpc-url $ARBITRUM_RPC_URL -vv --slow --broadcast --verify --verifier etherscan --etherscan-api-key $ETHERSCAN_API_KEY
 *      avalanche deployment script
 *      forge script scripts/DeployVaultWithCoreFacets.s.sol:DeployVaultWithCoreFacets --chain-id 43114 --rpc-url $AVALANCHE_RPC_URL -vv --slow --broadcast --verify --verifier etherscan --etherscan-api-key $ETHERSCAN_API_KEY
 *      base deployment script
 *      forge script scripts/DeployVaultWithCoreFacets.s.sol:DeployVaultWithCoreFacets --chain-id 8453 --rpc-url $BASE_RPC_URL -vv --slow --broadcast --verify --verifier etherscan --etherscan-api-key $ETHERSCAN_API_KEY
 *      flow evm deployment script
 *      forge script scripts/DeployVaultWithCoreFacets.s.sol:DeployVaultWithCoreFacets --chain-id 747 --rpc-url $FLOW_EVM_RPC_URL -vv --slow --broadcast --verify --verifier blockscout --verifier-url 'https://evm.flowscan.io/api/'
 *      plasma deployment script
 *      forge script scripts/DeployVaultWithCoreFacets.s.sol:DeployVaultWithCoreFacets --chain-id 9745 --rpc-url $PLASMA_RPC_URL -vv --slow --broadcast --verify --verifier blockscout --verifier-url 'https://plasmascan.to/api'
 */

contract DeployVaultWithCoreFacets is Script {
	IMoreVaultsRegistry public registry;
    IVaultsFactory public factory;

    DeployVaultConfig public config;
    DeployVaultConfig.FacetAddresses public facetAddresses;

	function setUp() public {
		registry = IMoreVaultsRegistry(vm.envAddress("VAULT_REGISTRY"));
        factory = IVaultsFactory(vm.envAddress("VAULTS_FACTORY"));
	}

	function run() public {
		uint256 pk = vm.envUint("PRIVATE_KEY");

         config = new DeployVaultConfig();

        config.initParamsForVaultCreation(
            vm.envAddress("OWNER"),
            vm.envAddress("CURATOR"),
            vm.envAddress("GUARDIAN"),
            vm.envAddress("FEE_RECIPIENT"),
            vm.envAddress("UNDERLYING_ASSET"),
            uint96(vm.envUint("FEE")),
            vm.envUint("DEPOSIT_CAPACITY"),
            vm.envUint("TIME_LOCK_PERIOD"),
            vm.envUint("MAX_SLIPPAGE_PERCENT"),
            vm.envString("VAULT_NAME"),
            vm.envString("VAULT_SYMBOL")
        );

        config.initMinter(vm.envAddress("CURVE_MINTER"));

        facetAddresses.diamondLoupe = vm.envAddress("DIAMOND_LOUPE_FACET");
        facetAddresses.accessControl = vm.envAddress("ACCESS_CONTROL_FACET");
        facetAddresses.configuration = vm.envAddress("CONFIGURATION_FACET");
        facetAddresses.multicall = vm.envAddress("MULTICALL_FACET");
        facetAddresses.vault = vm.envAddress("VAULT_FACET");
        facetAddresses.erc4626 = vm.envAddress("ERC4626_FACET");
        facetAddresses.erc7540 = vm.envAddress("ERC7540_FACET");
        facetAddresses.bridge = vm.envAddress("BRIDGE_FACET");
        facetAddresses.aaveV3 = vm.envAddress("AAVE_V3_FACET");
        facetAddresses.curve = vm.envAddress("CURVE_FACET");
        facetAddresses.curveLiquidityGaugeV6 = vm.envAddress("CURVE_GAUGE_V6_FACET");
        facetAddresses.multiRewards = vm.envAddress("MULTI_REWARDS_FACET");
        facetAddresses.moreLeverage = vm.envAddress("MORE_LEVERAGE_FACET");
        facetAddresses.uniswapV3 = vm.envAddress("UNISWAP_V3_FACET");

		vm.startBroadcast(pk);

		_deployVault();

		vm.stopBroadcast();
	}
    
    function _deployVault() internal {
       

        IDiamondCut.FacetCut[] memory cuts = config.getCoreCuts(facetAddresses);

        bytes32 salt = vm.envBytes32("SALT");

        // Deploy vault
        bytes memory accessControlFacetInitData = abi.encode(
            config.owner(),
            config.curator(),
            config.guardian()
        );
        address vaultAddress = factory.deployVault(
            cuts,
            accessControlFacetInitData,
            vm.envBool("IS_HUB"),
            salt
        );
        console.log("Vault deployed at:", vaultAddress);

        vm.writeFile(
            ".env.deployments",
            string(
                abi.encodePacked(
                    vm.readFile(".env.deployments"),
                    "VAULT_ADDRESS=",
                    vm.toString(vaultAddress),
                    "\n"
                )
            )
        );
        vm.writeFile(
            ".env",
            string(
                abi.encodePacked(
                    vm.readFile(".env"),
                    "VAULT_ADDRESS=",
                    vm.toString(vaultAddress),
                    "\n"
                )
            )
        );
    }
}