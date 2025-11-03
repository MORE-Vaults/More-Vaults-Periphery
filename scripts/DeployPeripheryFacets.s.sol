// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Script} from "forge-std/Script.sol";
import {console} from "forge-std/console.sol";
import {CREATE3} from "@solady/src/utils/CREATE3.sol";

import {IMoreVaultsRegistry} from "lib/More-Vaults-Core/src/interfaces/IMoreVaultsRegistry.sol";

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

/**
 * @title DeployPeripheryFacets
 * @notice Comprehensive deployment script for deploying facets across 6 chains:
 *         Flow EVM, Ethereum, Arbitrum, Avalanche, Plasma, Base
 * 
 * @dev This script handles:
 *      1. Deployment of all periphery facets.
 *      2. Updating registry with the new facets.
 *      3. Saving the addresses to the .env.deployments file.
 * 
 * @dev Usage:
 *      forge script scripts/DeployPeripheryFacets.s.sol:DeployPeripheryFacets --chain-id {CHAIN_ID} \
 *        --rpc-url {RPC_URL} -vv --slow --broadcast --verify
 *      ethereum mainnet deployment script
 *      forge script scripts/DeployPeripheryFacets.s.sol:DeployPeripheryFacets --chain-id 1 --rpc-url $ETH_MAINNET_RPC_URL -vv --slow --broadcast --verify --verifier etherscan --etherscan-api-key $ETHERSCAN_API_KEY
 *      arbitrum deployment script
 *      forge script scripts/DeployPeripheryFacets.s.sol:DeployPeripheryFacets --chain-id 42161 --rpc-url ARBITRUM_RPC_URL -vv --slow --broadcast --verify --verifier etherscan --etherscan-api-key $ETHERSCAN_API_KEY
 *      avalanche deployment script
 *      forge script scripts/DeployPeripheryFacets.s.sol:DeployPeripheryFacets --chain-id 43114 --rpc-url $AVALANCHE_RPC_URL -vv --slow --broadcast --verify --verifier etherscan --etherscan-api-key $ETHERSCAN_API_KEY
 *      base deployment script
 *      forge script scripts/DeployPeripheryFacets.s.sol:DeployPeripheryFacets --chain-id 8453 --rpc-url $BASE_RPC_URL -vv --slow --broadcast --verify --verifier etherscan --etherscan-api-key $ETHERSCAN_API_KEY
 *      flow evm deployment script
 *      forge script scripts/DeployPeripheryFacets.s.sol:DeployPeripheryFacets --chain-id 747 --rpc-url $FLOW_EVM_RPC_URL -vv --slow --broadcast --verify --verifier blockscout --verifier-url 'https://evm.flowscan.io/api/'
 *      plasma deployment script
 *      forge script scripts/DeployPeripheryFacets.s.sol:DeployPeripheryFacets --chain-id 9745 --rpc-url $PLASMA_RPC_URL -vv --slow --broadcast --verify --verifier blockscout --verifier-url 'https://plasmascan.to/api'
 */

contract DeployPeripheryFacets is Script {
	IMoreVaultsRegistry public registry;

	address public multiRewardsFacet;
	address public moreLeverageFacet;
	address public aaveV3Facet;
	address public curveFacet;
	address public curveGaugeV6Facet;
	address public uniswapV3Facet;

	function setUp() public {
		registry = IMoreVaultsRegistry(vm.envAddress("VAULT_REGISTRY"));
	}

	function run() public {
		uint256 pk = vm.envUint("PRIVATE_KEY");
		vm.startBroadcast(pk);

		_deployPeripheryFacets();
		_updateRegistry();
		_saveAddresses();

		vm.stopBroadcast();
	}

	function _deployPeripheryFacets() internal {
		multiRewardsFacet = CREATE3.deployDeterministic(
			type(MultiRewardsFacet).creationCode,
			keccak256(abi.encode("MultiRewardsFacetPeriphery", uint256(1)))
		);
		console.log("MultiRewardsFacet:", multiRewardsFacet);

		moreLeverageFacet = CREATE3.deployDeterministic(
			type(MoreLeverageFacet).creationCode,
			keccak256(abi.encode("MoreLeverageFacetPeriphery", uint256(1)))
		);
		console.log("MoreLeverageFacet:", moreLeverageFacet);

		aaveV3Facet = CREATE3.deployDeterministic(
			type(AaveV3Facet).creationCode,
			keccak256(abi.encode("AaveV3FacetPeriphery", uint256(1)))
		);
		console.log("AaveV3Facet:", aaveV3Facet);

		curveFacet = CREATE3.deployDeterministic(
			type(CurveFacet).creationCode,
			keccak256(abi.encode("CurveFacetPeriphery", uint256(1)))
		);
		console.log("CurveFacet:", curveFacet);

		curveGaugeV6Facet = CREATE3.deployDeterministic(
			type(CurveLiquidityGaugeV6Facet).creationCode,
			keccak256(abi.encode("CurveLiquidityGaugeV6FacetPeriphery", uint256(1)))
		);
		console.log("CurveLiquidityGaugeV6Facet:", curveGaugeV6Facet);

		uniswapV3Facet = CREATE3.deployDeterministic(
			type(UniswapV3Facet).creationCode,
			keccak256(abi.encode("UniswapV3FacetPeriphery", uint256(1)))
		);
		console.log("UniswapV3Facet:", uniswapV3Facet);
	}

	function _updateRegistry() internal {
		// MultiRewardsFacet
		{
			bytes4[] memory selectors = new bytes4[](5);
			selectors[0] = IMultiRewardsFacet.accountingMultiRewardsFacet.selector;
			selectors[1] = IMultiRewardsFacet.stake.selector;
			selectors[2] = IMultiRewardsFacet.withdraw.selector;
			selectors[3] = IMultiRewardsFacet.getReward.selector;
			selectors[4] = IMultiRewardsFacet.exit.selector;
			registry.addFacet(multiRewardsFacet, selectors);
			console.log("Registry: MultiRewardsFacet selectors added");
		}

		// MoreLeverageFacet
		{
			bytes4[] memory selectors = new bytes4[](9);
			selectors[0] = IMoreLeverageFacet.accountingMoreLeverageFacet.selector;
			selectors[1] = IMoreLeverageFacet.investWithToken.selector;
			selectors[2] = IMoreLeverageFacet.investWithNative.selector;
			selectors[3] = IMoreLeverageFacet.exitToToken.selector;
			selectors[4] = IMoreLeverageFacet.exitToNative.selector;
			selectors[5] = IMoreLeverageFacet.rebalanceUp.selector;
			selectors[6] = IMoreLeverageFacet.forceRebalanceUp.selector;
			selectors[7] = IMoreLeverageFacet.rebalanceDown.selector;
			selectors[8] = IMoreLeverageFacet.forceRebalanceDown.selector;
			registry.addFacet(moreLeverageFacet, selectors);
			console.log("Registry: MoreLeverageFacet selectors added");
		}

		// AaveV3Facet
		{
			bytes4[] memory selectors = new bytes4[](13);
			selectors[0] = IAaveV3Facet.accountingAaveV3Facet.selector;
			selectors[1] = IAaveV3Facet.supply.selector;
			selectors[2] = IAaveV3Facet.withdraw.selector;
			selectors[3] = IAaveV3Facet.borrow.selector;
			selectors[4] = IAaveV3Facet.repay.selector;
			selectors[5] = IAaveV3Facet.repayWithATokens.selector;
			selectors[6] = IAaveV3Facet.swapBorrowRateMode.selector;
			selectors[7] = IAaveV3Facet.rebalanceStableBorrowRate.selector;
			selectors[8] = IAaveV3Facet.setUserUseReserveAsCollateral.selector;
			selectors[9] = IAaveV3Facet.flashLoan.selector;
			selectors[10] = IAaveV3Facet.flashLoanSimple.selector;
			selectors[11] = IAaveV3Facet.setUserEMode.selector;
			selectors[12] = IAaveV3Facet.claimAllRewards.selector;
			registry.addFacet(aaveV3Facet, selectors);
			console.log("Registry: AaveV3Facet selectors added");
		}

		// CurveFacet
		{
			bytes4[] memory selectors = new bytes4[](3);
			selectors[0] = ICurveFacet.accountingCurveFacet.selector;
			selectors[1] = ICurveFacet.exchange.selector;
			selectors[2] = ICurveFacet.exchangeNg.selector;
			registry.addFacet(curveFacet, selectors);
			console.log("Registry: CurveFacet selectors added");
		}

		// CurveLiquidityGaugeV6Facet
		{
			bytes4[] memory selectors = new bytes4[](5);
			selectors[0] = ICurveLiquidityGaugeV6Facet.accountingCurveLiquidityGaugeV6Facet.selector;
			selectors[1] = ICurveLiquidityGaugeV6Facet.depositCurveGaugeV6.selector;
			selectors[2] = ICurveLiquidityGaugeV6Facet.withdrawCurveGaugeV6.selector;
			selectors[3] = ICurveLiquidityGaugeV6Facet.claimRewardsCurveGaugeV6.selector;
			selectors[4] = ICurveLiquidityGaugeV6Facet.mintCRV.selector;
			registry.addFacet(curveGaugeV6Facet, selectors);
			console.log("Registry: CurveLiquidityGaugeV6Facet selectors added");
		}

		// UniswapV3Facet
		{
			bytes4[] memory selectors = new bytes4[](4);
			selectors[0] = IUniswapV3Facet.exactInputSingle.selector;
			selectors[1] = IUniswapV3Facet.exactInput.selector;
			selectors[2] = IUniswapV3Facet.exactOutputSingle.selector;
			selectors[3] = IUniswapV3Facet.exactOutput.selector;
			registry.addFacet(uniswapV3Facet, selectors);
			console.log("Registry: UniswapV3Facet selectors added");
		}
	}

	function _saveAddresses() internal {
		string memory existingContent = "";
		try vm.readFile(".env.deployments") returns (string memory content) {
			existingContent = content;
		} catch {
			existingContent = "";
		}

		string memory deploymentsContent = string(
			abi.encodePacked(
				existingContent,
				"# PERIPHERY FACETS\n",
				"MULTI_REWARDS_FACET=",
				vm.toString(multiRewardsFacet),
				"\n",
				"MORE_LEVERAGE_FACET=",
				vm.toString(moreLeverageFacet),
				"\n",
				"AAVE_V3_FACET=",
				vm.toString(aaveV3Facet),
				"\n",
				"CURVE_FACET=",
				vm.toString(curveFacet),
				"\n",
				"CURVE_GAUGE_V6_FACET=",
				vm.toString(curveGaugeV6Facet),
				"\n",
				"UNISWAP_V3_FACET=",
				vm.toString(uniswapV3Facet),
				"\n"
			)
		);
		vm.writeFile(".env.deployments", deploymentsContent);

		string memory envContent = "";
		try vm.readFile(".env") returns (string memory content2) {
			envContent = content2;
		} catch {
			envContent = "";
		}

		vm.writeFile(
			".env",
			string(
				abi.encodePacked(
					envContent,
					"\n# PERIPHERY FACETS\n",
					"MULTI_REWARDS_FACET=",
					vm.toString(multiRewardsFacet),
					"\n",
					"MORE_LEVERAGE_FACET=",
					vm.toString(moreLeverageFacet),
					"\n",
					"AAVE_V3_FACET=",
					vm.toString(aaveV3Facet),
					"\n",
					"CURVE_FACET=",
					vm.toString(curveFacet),
					"\n",
					"CURVE_GAUGE_V6_FACET=",
					vm.toString(curveGaugeV6Facet),
					"\n",
					"UNISWAP_V3_FACET=",
					vm.toString(uniswapV3Facet),
					"\n"
				)
			)
		);
	}
}
