// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {FuzzTest} from './FuzzTest.t.sol';
import {IEBORequestModule, IOracle} from './Setup.t.sol';

contract Reproducers is FuzzTest {
  function test_debug() public {
    vm.roll(55_341);
    vm.warp(292_791);
    vm.prank(0x0000000000000000000000000000000000080000);
    this.property_requesterCanAlwaysCreateRequest(
      0, 91_936_153_333_790_985_814_765_645_281_331_945_670_085_017_288_440_355_350_976_283_151_607_122_591_831
    );

    vm.roll(114_433);
    vm.warp(791_132);
    vm.prank(0x0000000000000000000000000000000000080000);
    this.property_finalizeAfterDeadline(
      13_479_973_333_575_319_897_333_507_543_509_815_336_818_572_211_270_290_147_286_325_345_251,
      107_839_786_668_602_559_178_668_057_886_353_385_264_177_471_300_505_974_851_760_065_510_272
    );

    vm.roll(164_579);
    vm.warp(1_050_332);
    vm.prank(0x00000000000000000000000000000000000a0000);
    this.property_requesterCanAlwaysCreateRequest(0, 300_000_000_001_847_143);

    vm.roll(225_050);
    vm.warp(1_491_370);
    vm.prank(0x00000000000000000000000000000000000a0000);
    this.property_requesterCanAlwaysCreateRequest(
      0, 115_792_089_237_316_195_423_570_985_008_687_907_853_269_984_665_640_564_039_456_584_007_913_130_122_499
    );
  }
}
