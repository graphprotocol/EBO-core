// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {FuzzTest} from './FuzzTest.t.sol';
import {IEBORequestModule, IOracle} from './Setup.t.sol';

contract Reproducers is FuzzTest {
  // forge test --match-test test_property_proposerProposeBeforeDeadline_0 -vv

  function test_property_proposerProposeBeforeDeadline_0() public {
    vm.roll(3);
    vm.warp(5);
    vm.prank(0x0000000000000000000000000000000000050000);
    this.property_requesterCanAlwaysCreateRequest(
      374_144_410_540_673_166_053_842_224_195_120_560_619_866_525_050_602,
      5_986_310_706_507_378_352_962_293_074_772_827_676_701_747_093_414_338
    );

    vm.roll(3);
    vm.warp(5);
    vm.prank(0x0000000000000000000000000000000000080000);
    this.property_proposerProposeBeforeDeadline(
      28_269_553_036_454_149_273_332_760_011_729_145_844_444_279_663_245_845_661_993_448_680_761_270_657
    );

    vm.roll(3);
    vm.warp(5);
    vm.prank(0x00000000000000000000000000000000000a0000);
    this.property_disputerCanAlwaysCreateDispute(
      52_656_145_834_278_593_348_801_540_361_656_756_882_899_066_090_699_848_781_561_730_236,
      23_384_028_043_587_125_922_018_477_620_072_735_176_296_069_636_430
    );

    vm.roll(3);
    vm.warp(5);
    vm.prank(0x0000000000000000000000000000000000080000);
    this.property_proposerProposeBeforeDeadline(2_106_197_910_122_343_031_135_180_017_583_558_693_042_066_481_234);
  }
}
