   // SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {CREATE3} from "@solady/src/utils/CREATE3.sol";

import {IMoreVaultsRegistry} from "@More-Vaults-Core/src/interfaces/IMoreVaultsRegistry.sol";
import {IVaultsFactory} from "@More-Vaults-Core/src/interfaces/IVaultsFactory.sol";
import {IMulticallFacet} from "@More-Vaults-Core/src/interfaces/facets/IMulticallFacet.sol";

import {DeployVaultConfig, IDiamondCut} from "./config/DeployVaultConfig.s.sol";

/**
 * @title AddCurveLiquidityGaugeV6Facet
 * @notice Script for adding the Curve facet to a vault
 * 
 * @dev Usage:
 *      forge script scripts/AddCurveLiquidityGaugeV6Facet.s.sol:AddCurveLiquidityGaugeV6Facet --chain-id {CHAIN_ID} \
 *        --rpc-url {RPC_URL} -vv --slow --broadcast --verify
 *      ethereum mainnet deployment script
 *      forge script scripts/AddCurveLiquidityGaugeV6Facet.s.sol:AddCurveLiquidityGaugeV6Facet --chain-id 1 --rpc-url $ETH_MAINNET_RPC_URL -vv --slow --broadcast
 *      arbitrum deployment script
 *      forge script scripts/AddCurveLiquidityGaugeV6Facet.s.sol:AddCurveLiquidityGaugeV6Facet --chain-id 42161 --rpc-url $ARBITRUM_RPC_URL -vv --slow --broadcast
 *      avalanche deployment script
 *      forge script scripts/AddCurveLiquidityGaugeV6Facet.s.sol:AddCurveLiquidityGaugeV6Facet --chain-id 43114 --rpc-url $AVALANCHE_RPC_URL -vv --slow --broadcast
 *      base deployment script
 *      forge script scripts/AddCurveLiquidityGaugeV6Facet.s.sol:AddCurveLiquidityGaugeV6Facet --chain-id 8453 --rpc-url $BASE_RPC_URL -vv --slow --broadcast --verify
 *      flow evm deployment script
 *      forge script scripts/AddCurveLiquidityGaugeV6Facet.s.sol:AddCurveLiquidityGaugeV6Facet --chain-id 747 --rpc-url $FLOW_EVM_RPC_URL -vv --slow --broadcast --verify
 *      plasma deployment script
 *      forge script scripts/AddCurveLiquidityGaugeV6Facet.s.sol:AddCurveLiquidityGaugeV6Facet --chain-id 9745 --rpc-url $PLASMA_RPC_URL -vv --slow --broadcast --verify
 */

contract AddCurveLiquidityGaugeV6Facet is Script {
	IMoreVaultsRegistry public registry;
    IVaultsFactory public factory;

    DeployVaultConfig public config;
    DeployVaultConfig.FacetAddresses public facetAddresses;

	function setUp() public {
		registry = IMoreVaultsRegistry(vm.envAddress("VAULT_REGISTRY"));
        factory = IVaultsFactory(vm.envAddress("VAULTS_FACTORY"));
	}

	function run() public {
        config = new DeployVaultConfig();

        facetAddresses.curveLiquidityGaugeV6 = vm.envAddress("CURVE_GAUGE_V6_FACET");
        
		uint256 pk = vm.envUint("PRIVATE_KEY");
		vm.startBroadcast(pk);

		_addFacet();

		vm.stopBroadcast();
	}
    
    function _addFacet() internal {        
        address minter = vm.envOr("CURVE_MINTER", address(0));
        if (minter == address(0)) {
            revert("CURVE_MINTER is not set");
        }
        config.initMinter(minter);

        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](1); 
        cuts[0] = config.getCurveLiquidityGaugeV6Cut(facetAddresses);

        address vaultAddress = vm.envAddress("VAULT_ADDRESS");

        bytes[] memory actions = new bytes[](1);
        actions[0] = abi.encodeWithSelector(IDiamondCut.diamondCut.selector, cuts);
        IMulticallFacet(vaultAddress).submitActions(
            actions
        );
        console.log("Curve Liquidity Gauge V6 facet has been added to the vault at:", vaultAddress);
    }
}