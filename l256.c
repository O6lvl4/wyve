#include <math.h>
#include <stdint.h>
#include <string.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
static const double tableNear[]={
        0x1.6ap0, 0x1.68p0, 0x1.66p0, 0x1.64p0, 0x1.62p0, 0x1.6p0, 0x1.5ep0, 0x1.5cp0, 0x1.5ap0, 0x1.58p0, 0x1.56p0,
        0x1.56p0, 0x1.54p0, 0x1.52p0, 0x1.5p0, 0x1.4ep0, 0x1.4cp0, 0x1.4ap0, 0x1.4ap0, 0x1.48p0, 0x1.46p0, 0x1.44p0,
        0x1.42p0, 0x1.4p0, 0x1.4p0, 0x1.3ep0, 0x1.3cp0, 0x1.3ap0, 0x1.3ap0, 0x1.38p0, 0x1.36p0, 0x1.34p0, 0x1.34p0,
        0x1.32p0, 0x1.3p0, 0x1.3p0, 0x1.2ep0, 0x1.2cp0, 0x1.2cp0, 0x1.2ap0, 0x1.28p0, 0x1.26p0, 0x1.26p0, 0x1.24p0,
        0x1.24p0, 0x1.22p0, 0x1.2p0, 0x1.2p0, 0x1.1ep0, 0x1.1cp0, 0x1.1cp0, 0x1.1ap0, 0x1.1ap0, 0x1.18p0, 0x1.16p0,
        0x1.16p0, 0x1.14p0, 0x1.14p0, 0x1.12p0, 0x1.1p0, 0x1.1p0, 0x1.0ep0, 0x1.0ep0, 0x1.0cp0, 0x1.0cp0, 0x1.0ap0,
        0x1.0ap0, 0x1.08p0, 0x1.08p0, 0x1.06p0, 0x1.04p0, 0x1.04p0, 0x1.02p0, 0x1.02p0, 1.0, 1.0, 0x1.fcp-1,
        0x1.f8p-1, 0x1.f4p-1, 0x1.fp-1, 0x1.ecp-1, 0x1.e8p-1, 0x1.e4p-1, 0x1.e2p-1, 0x1.dep-1, 0x1.dap-1, 0x1.d6p-1,
        0x1.d4p-1, 0x1.dp-1, 0x1.ccp-1, 0x1.cap-1, 0x1.c6p-1, 0x1.c4p-1, 0x1.cp-1, 0x1.bep-1, 0x1.bap-1, 0x1.b8p-1,
        0x1.b4p-1, 0x1.b2p-1, 0x1.aep-1, 0x1.acp-1, 0x1.aap-1, 0x1.a6p-1, 0x1.a4p-1, 0x1.ap-1, 0x1.9ep-1, 0x1.9cp-1,
        0x1.9ap-1, 0x1.96p-1, 0x1.94p-1, 0x1.92p-1, 0x1.9p-1, 0x1.8cp-1, 0x1.8ap-1, 0x1.88p-1, 0x1.86p-1, 0x1.84p-1,
        0x1.82p-1, 0x1.7ep-1, 0x1.7cp-1, 0x1.7ap-1, 0x1.78p-1, 0x1.76p-1, 0x1.74p-1, 0x1.72p-1, 0x1.7p-1, 0x1.6ep-1,
        0x1.6cp-1,
    };
static const double tableLog[]={
        -0x1.62c82f2b9cp-2, -0x1.5d1bdbf581p-2, -0x1.5767717456p-2, -0x1.51aad872ep-2, -0x1.4be5f95778p-2,
        -0x1.4618bc21c6p-2, -0x1.404308686ap-2, -0x1.3a64c55694p-2, -0x1.347dd9a988p-2, -0x1.2e8e2bae12p-2,
        -0x1.2895a13de8p-2, -0x1.2895a13de8p-2, -0x1.22941fbcf8p-2, -0x1.1c898c169ap-2, -0x1.1675cababap-2,
        -0x1.1058bf9ae5p-2, -0x1.0a324e2739p-2, -0x1.0402594b4dp-2, -0x1.0402594b4dp-2, -0x1.fb9186d5e4p-3,
        -0x1.ef0adcbdc6p-3, -0x1.e27076e2bp-3, -0x1.d5c216b4fcp-3, -0x1.c8ff7c79aap-3, -0x1.c8ff7c79aap-3,
        -0x1.bc286742d8p-3, -0x1.af3c94e80cp-3, -0x1.a23bc1fe2cp-3, -0x1.a23bc1fe2cp-3, -0x1.9525a9cf46p-3,
        -0x1.87fa06520cp-3, -0x1.7ab890210ep-3, -0x1.7ab890210ep-3, -0x1.6d60fe719ep-3, -0x1.5ff3070a7ap-3,
        -0x1.5ff3070a7ap-3, -0x1.526e5e3a1cp-3, -0x1.44d2b6ccb8p-3, -0x1.44d2b6ccb8p-3, -0x1.371fc201e8p-3,
        -0x1.29552f82p-3, -0x1.1b72ad52f6p-3, -0x1.1b72ad52f6p-3, -0x1.0d77e7cd08p-3, -0x1.0d77e7cd08p-3,
        -0x1.fec9131dcp-4, -0x1.e27076e2bp-4, -0x1.e27076e2bp-4, -0x1.c5e548f5bcp-4, -0x1.a926d3a4acp-4,
        -0x1.a926d3a4acp-4, -0x1.8c345d6318p-4, -0x1.8c345d6318p-4, -0x1.6f0d28ae58p-4, -0x1.51b073f06p-4,
        -0x1.51b073f06p-4, -0x1.341d7961bcp-4, -0x1.341d7961bcp-4, -0x1.16536eea38p-4, -0x1.f0a30c0118p-5,
        -0x1.f0a30c0118p-5, -0x1.b42dd71198p-5, -0x1.b42dd71198p-5, -0x1.77458f633p-5, -0x1.77458f633p-5,
        -0x1.39e87b9fe8p-5, -0x1.39e87b9fe8p-5, -0x1.f829b0e78p-6, -0x1.f829b0e78p-6, -0x1.7b91b07d6p-6,
        -0x1.fc0a8b0fcp-7, -0x1.fc0a8b0fcp-7, -0x1.fe02a6b1p-8, -0x1.fe02a6b1p-8, 0.0, 0.0, 0x1.010157588p-7,
        0x1.020565893p-6, 0x1.8492528c9p-6, 0x1.0415d89e78p-5, 0x1.466aed42ep-5, 0x1.894aa149f8p-5, 0x1.ccb73cddd8p-5,
        0x1.eea31c0068p-5, 0x1.1973bd1464p-4, 0x1.3bdf5a7d2p-4, 0x1.5e95a4d978p-4, 0x1.700d30aeacp-4,
        0x1.9335e5d594p-4, 0x1.b6ac88dad4p-4, 0x1.c885801bc4p-4, 0x1.ec739830ap-4, 0x1.fe89139dbcp-4,
        0x1.1178e8227ep-3, 0x1.1aa2b7e24p-3, 0x1.2d1610c868p-3, 0x1.365fcb015ap-3, 0x1.4913d8333cp-3,
        0x1.527e5e4a1cp-3, 0x1.6574ebe8c2p-3, 0x1.6f0128b756p-3, 0x1.7898d85444p-3, 0x1.8beafeb39p-3,
        0x1.95a5adcf7p-3, 0x1.a93ed3c8aep-3, 0x1.b31d8575bcp-3, 0x1.bd087383bep-3, 0x1.c6ffbc6fp-3, 0x1.db13db0d48p-3,
        0x1.e530effe72p-3, 0x1.ef5ade4ddp-3, 0x1.f991c6cb3cp-3, 0x1.07138604d6p-2, 0x1.0c42d67616p-2,
        0x1.1178e8227ep-2, 0x1.16b5ccbadp-2, 0x1.1bf99635a7p-2, 0x1.214456d0ecp-2, 0x1.2bef07cdc9p-2,
        0x1.314f1e1d36p-2, 0x1.36b6776be1p-2, 0x1.3c25277333p-2, 0x1.419b423d5fp-2, 0x1.4718dc271cp-2,
        0x1.4c9e09e173p-2, 0x1.522ae0738ap-2, 0x1.57bf753c8dp-2, 0x1.5d5bddf596p-2,
    };
static const double tableLogRest[]={
        -0x1.e54bdbd7c8a98p-44, 0x1.8d6bdc9c7c238p-44, 0x1.64ead9524d7cap-44, 0x1.f4bd8db0a7cc1p-44,
        0x1.d7c92cd9ad824p-44, 0x1.3d82f484c84ccp-46, -0x1.f8ef43049f7d3p-44, -0x1.7a71cbcd735dp-44,
        0x1.5594dd4c58092p-45, 0x1.67b1e99b72bd8p-45, -0x1.a8d7ad24c13fp-44, -0x1.a8d7ad24c13fp-44,
        0x1.a6976f5eb0963p-44, 0x1.81410e5c62affp-44, -0x1.8380e731f55c4p-44, 0x1.4ab9d817d52cdp-44,
        -0x1.c6bee7ef4030ep-47, -0x1.036b89ef42d7fp-48, -0x1.036b89ef42d7fp-48, 0x1.d572aab993c87p-47,
        0x1.b26b79c86af24p-45, 0x1.a342c2af0003cp-44, 0x1.1ba91bbca681bp-45, 0x1.7794f689f8434p-45,
        0x1.7794f689f8434p-45, -0x1.9ac53f39d121cp-44, 0x1.a4e633fcd9066p-52, 0x1.539cd91dc9f0bp-44,
        0x1.539cd91dc9f0bp-44, 0x1.297137d9f158fp-44, -0x1.22120401202fcp-44, 0x1.bdb9072534a58p-45,
        0x1.bdb9072534a58p-45, 0x1.bc6e557134767p-44, 0x1.8586f183bebf2p-44, 0x1.8586f183bebf2p-44,
        0x1.790ba37fc5238p-44, 0x1.70cc16135783cp-46, 0x1.70cc16135783cp-46, -0x1.ee8779b2d8abcp-44,
        0x1.5b967f4471dfcp-44, -0x1.e80a41811a396p-45, -0x1.e80a41811a396p-45, -0x1.cb2cd2ee2f482p-44,
        -0x1.cb2cd2ee2f482p-44, 0x1.54555d1ae6607p-44, 0x1.a342c2af0003cp-45, 0x1.a342c2af0003cp-45,
        -0x1.d0c57585fbe06p-46, -0x1.563650bd22a9cp-44, -0x1.563650bd22a9cp-44, -0x1.b20f5acb42a66p-44,
        -0x1.b20f5acb42a66p-44, 0x1.4b4641b664613p-44, -0x1.83f69278e686ap-44, -0x1.83f69278e686ap-44,
        -0x1.1d0929983761p-44, -0x1.1d0929983761p-44, 0x1.47c5e768fa309p-46, 0x1.d599e83368e91p-45,
        0x1.d599e83368e91p-45, 0x1.c827ae5d6704cp-46, 0x1.c827ae5d6704cp-46, 0x1.181dce586af09p-44,
        0x1.181dce586af09p-44, -0x1.eafd480ad9015p-44, -0x1.eafd480ad9015p-44, -0x1.980267c7e09e4p-45,
        -0x1.980267c7e09e4p-45, 0x1.3b955b602ace4p-44, -0x1.f1e7cf6d3a69cp-50, -0x1.f1e7cf6d3a69cp-50,
        -0x1.9e23f0dda40e4p-46, -0x1.9e23f0dda40e4p-46, 0.0, 0.0, 0x1.bce251998b506p-44, 0x1.611d27c8e8417p-44,
        -0x1.aa0ba325a0c34p-45, -0x1.dddc7f461c516p-44, -0x1.c167375bdfd28p-45, 0x1.9a19a8be97661p-44,
        0x1.965c36e09f5fep-44, 0x1.c3dd83606d891p-44, 0x1.566d154f930b3p-44, -0x1.19bd0ad125895p-44,
        0x1.1cb7ce1d17171p-44, 0x1.c1e8da99ded32p-49, 0x1.3115c3abd47dap-45, 0x1.b1bdff50225c7p-44,
        0x1.646d1c65aacd3p-45, 0x1.11fcba80cdd1p-44, 0x1.56594d82f7a82p-44, 0x1.1ef78ce2d07f2p-45,
        -0x1.1ac38dde3b366p-44, 0x1.39d6ccb81b4a1p-47, -0x1.fd3a0afb9691bp-44, -0x1.53e43558124c4p-44,
        -0x1.4e60b8d4b411dp-44, -0x1.98c1d34f0f462p-44, 0x1.577390d31ef0fp-44, 0x1.8e67be3dbaf3fp-44,
        -0x1.73d54aae92cd1p-47, 0x1.7f22858a0ff6fp-47, -0x1.8724350562169p-45, 0x1.c794e562a63cbp-44,
        -0x1.d4bc4595412b6p-45, 0x1.ee138d3a69d43p-44, 0x1.2806a847527e6p-44, -0x1.fdbdbb13f7c18p-44,
        -0x1.a211565bb8e11p-51, -0x1.90d04cd7cc834p-44, -0x1.e76324e912b17p-44, 0x1.7188b163ceae9p-45,
        0x1.1ef78ce2d07f2p-44, -0x1.23299042d74bfp-44, -0x1.1ac89575c2125p-44, -0x1.caf0428b728a3p-44,
        0x1.a9cfa4a5004f4p-45, -0x1.8e27ad3213cb8p-45, 0x1.16ecdb0f177c8p-46, 0x1.83b54b606bd5cp-46,
        -0x1.ce379226de3ecp-44, 0x1.06c18fb4c14c5p-44, -0x1.e20891b0ad8a4p-45, 0x1.ebe708164c759p-45,
        0x1.fadedee5d40efp-46, -0x1.a0b2a08a465dcp-47,
    };
static const double tableLog2[]={
        -0x1.ffd799a840000p-2, -0x1.f7a8568cb0000p-2, -0x1.ef6d673290000p-2, -0x1.e726aa1e74000p-2,
        -0x1.ded3fd4424000p-2, -0x1.d6753e0330000p-2, -0x1.ce0a4923a4000p-2, -0x1.c592fad294000p-2,
        -0x1.bd0f2e9e78000p-2, -0x1.b47ebf7388000p-2, -0x1.abe18797f0000p-2, -0x1.abe18797f0000p-2,
        -0x1.a33760a7f8000p-2, -0x1.9a802391e4000p-2, -0x1.91bba891f0000p-2, -0x1.88e9c72e0c000p-2,
        -0x1.800a563160000p-2, -0x1.771d2ba7f0000p-2, -0x1.771d2ba7f0000p-2, -0x1.6e221cd9d0000p-2,
        -0x1.6518fe4678000p-2, -0x1.5c01a39fbc000p-2, -0x1.52dbdfc4c8000p-2, -0x1.49a784bcd0000p-2,
        -0x1.49a784bcd0000p-2, -0x1.406463b1b0000p-2, -0x1.37124cea4c000p-2, -0x1.2db10fc4d8000p-2,
        -0x1.2db10fc4d8000p-2, -0x1.24407ab0e0000p-2, -0x1.1ac05b2920000p-2, -0x1.11307dad30000p-2,
        -0x1.11307dad30000p-2, -0x1.0790adbb04000p-2, -0x1.fbc16b9028000p-3, -0x1.fbc16b9028000p-3,
        -0x1.e840be74e8000p-3, -0x1.d49ee4c328000p-3, -0x1.d49ee4c328000p-3, -0x1.c0db6cdd98000p-3,
        -0x1.acf5e2db50000p-3, -0x1.98edd077e8000p-3, -0x1.98edd077e8000p-3, -0x1.84c2bd02f0000p-3,
        -0x1.84c2bd02f0000p-3, -0x1.70742d4ef0000p-3, -0x1.5c01a39fc0000p-3, -0x1.5c01a39fc0000p-3,
        -0x1.476a9f9840000p-3, -0x1.32ae9e2788000p-3, -0x1.32ae9e2788000p-3, -0x1.1dcd197550000p-3,
        -0x1.1dcd197550000p-3, -0x1.08c588cda8000p-3, -0x1.e72ec11800000p-4, -0x1.e72ec11800000p-4,
        -0x1.bc84240ae0000p-4, -0x1.bc84240ae0000p-4, -0x1.918a16e460000p-4, -0x1.663f6fac90000p-4,
        -0x1.663f6fac90000p-4, -0x1.3aa2fdd280000p-4, -0x1.3aa2fdd280000p-4, -0x1.0eb389fa30000p-4,
        -0x1.0eb389fa30000p-4, -0x1.c4dfab90a0000p-5, -0x1.c4dfab90a0000p-5, -0x1.6bad3758e0000p-5,
        -0x1.6bad3758e0000p-5, -0x1.11cd1d5140000p-5, -0x1.6e79685c40000p-6, -0x1.6e79685c40000p-6,
        -0x1.6fe50b6f00000p-7, -0x1.6fe50b6f00000p-7, 0.0, 0.0, 0x1.72c7ba2100000p-7, 0x1.743ee86200000p-6,
        0x1.184b8e4c60000p-5, 0x1.77394c9da0000p-5, 0x1.d6ebd1f200000p-5, 0x1.1bb32a6000000p-4, 0x1.4c560fe690000p-4,
        0x1.64ce26c060000p-4, 0x1.960caf9ac0000p-4, 0x1.c7b528b710000p-4, 0x1.f9c95dc1d0000p-4, 0x1.097e38ce60000p-3,
        0x1.22dadc2ab0000p-3, 0x1.3c6fb650d0000p-3, 0x1.494f863b90000p-3, 0x1.633a8bf438000p-3, 0x1.7046031c78000p-3,
        0x1.8a8980abf8000p-3, 0x1.97c1cb13c8000p-3, 0x1.b2602497d8000p-3, 0x1.bfc67a8000000p-3, 0x1.dac22d3e48000p-3,
        0x1.e857d3d360000p-3, 0x1.01d9bbcfa8000p-2, 0x1.08bce0d960000p-2, 0x1.0fa848044c000p-2, 0x1.1d982c9d54000p-2,
        0x1.249cd2b13c000p-2, 0x1.32bfee3710000p-2, 0x1.39de8e1558000p-2, 0x1.4106017c40000p-2, 0x1.48365e695c000p-2,
        0x1.56b22e6b58000p-2, 0x1.5dfdcf1eec000p-2, 0x1.6552b49988000p-2, 0x1.6cb0f6865c000p-2, 0x1.7b89f02cf4000p-2,
        0x1.8304d90c10000p-2, 0x1.8a8980abfc000p-2, 0x1.921800924c000p-2, 0x1.99b072a96c000p-2, 0x1.a152f14298000p-2,
        0x1.b0b67f4f48000p-2, 0x1.b877c57b1c000p-2, 0x1.c043859e30000p-2, 0x1.c819dc2d44000p-2, 0x1.cffae611ac000p-2,
        0x1.d7e6c0abc4000p-2, 0x1.dfdd89d588000p-2, 0x1.e7df5fe538000p-2, 0x1.efec61b010000p-2, 0x1.f804ae8d0c000p-2
    };
static const double tableLog2Rest[]={
        0x1.9518ce032f41dp-48, -0x1.b3b3864c60011p-44, 0x1.ddf82e1fe57c7p-42, -0x1.4d20c519e12f4p-42,
        0x1.3676289cd3dd4p-43, 0x1.5f101c141e670p-42, -0x1.87cc95d0a2ee8p-42, -0x1.b567e7ee54aefp-42,
        -0x1.030ab442ce320p-42, -0x1.50520a377c7ecp-45, -0x1.f48e1a4725559p-42, -0x1.f48e1a4725559p-42,
        0x1.faf6283bf2868p-42, 0x1.cd0cb4492f1bcp-42, -0x1.708b4b2b5056cp-42, 0x1.bb4b69336b66ep-43,
        -0x1.c5432aeb609f5p-42, 0x1.3106e404cabb7p-44, 0x1.3106e404cabb7p-44, -0x1.9bcaf1aa4168ap-43,
        0x1.1646b761c48dep-44, -0x1.6879fa00b120ap-42, -0x1.6b37dcf60e620p-42, -0x1.b8afe492bf6ffp-42,
        -0x1.b8afe492bf6ffp-42, -0x1.125d6cbcd1095p-44, -0x1.bd9b32266d92cp-43, -0x1.aaf6f137a3d8cp-42,
        -0x1.aaf6f137a3d8cp-42, -0x1.ce60916e52e91p-44, 0x1.f1f5ae718f241p-43, -0x1.6eb9612e0b4f3p-43,
        -0x1.6eb9612e0b4f3p-43, 0x1.fed21f9cb2cc5p-43, 0x1.7f5dc57266758p-43, 0x1.7f5dc57266758p-43,
        0x1.5b338360c2ae2p-43, 0x1.3481b85a54d7fp-42, 0x1.3481b85a54d7fp-42, 0x1.908df8ec933b3p-42,
        0x1.36c101ee13440p-43, 0x1.e41fa0a62e6aep-44, 0x1.e41fa0a62e6aep-44, -0x1.d97ee9124773bp-46,
        -0x1.d97ee9124773bp-46, -0x1.3f94e00e7d6bcp-46, 0x1.4bc302ffa76fbp-42, 0x1.4bc302ffa76fbp-42,
        0x1.1659d8e2d7d38p-44, -0x1.70d0fa8f9603bp-42, -0x1.70d0fa8f9603bp-42, -0x1.5bdaf522a183cp-42,
        -0x1.5bdaf522a183cp-42, 0x1.871a7610e40bdp-45, 0x1.69378d0928989p-42, 0x1.69378d0928989p-42,
        0x1.51167134e9647p-42, 0x1.51167134e9647p-42, -0x1.9ad57391924a7p-43, -0x1.3167ccc538261p-44,
        -0x1.3167ccc538261p-44, 0x1.c7a4ff65ddbc9p-45, 0x1.c7a4ff65ddbc9p-45, 0x1.819530c22d152p-42,
        0x1.819530c22d152p-42, -0x1.56bde9f1f0d3dp-42, -0x1.56bde9f1f0d3dp-42, -0x1.fb0e626c0de13p-42,
        -0x1.fb0e626c0de13p-42, 0x1.97da24fd75f61p-42, 0x1.2dd67591d81dfp-42, 0x1.2dd67591d81dfp-42,
        0x1.ef5d00e390a00p-44, 0x1.ef5d00e390a00p-44, 0.0, 0.0, -0x1.19b14945cf6bap-44, -0x1.95539356f93dcp-43,
        -0x1.2a0fadb83e4fep-42, -0x1.4e55443478fe0p-42, -0x1.401fbaaa67e3cp-45, 0x1.52743318a8a57p-42,
        -0x1.41dfc7d7c3321p-42, 0x1.c55ad0f90a497p-42, -0x1.20d8486e9222ap-42, -0x1.c760bc9b188c4p-45,
        0x1.164e932b2d51cp-44, 0x1.924ae921f7ecap-45, 0x1.a4b69691d7994p-42, -0x1.0d7af4dda9c36p-42,
        -0x1.065a2ac5ac35fp-42, -0x1.8f7aac147fdc1p-46, 0x1.f84be19cb9578p-43, 0x1.e9933354dbf17p-42,
        -0x1.3f7a55cd2af4cp-47, -0x1.65d3990cb67bap-42, -0x1.667f21fa8423fp-44, -0x1.f1680dd458fb2p-42,
        0x1.367bde40c5e6dp-43, -0x1.e2ba25d9aeffdp-42, -0x1.7204f55bbf90dp-44, -0x1.95def21f8497bp-43,
        -0x1.8f7ca2cff7b90p-42, 0x1.ad89a083e072ap-43, -0x1.1979a5db68722p-42, 0x1.f6f7f2b4bd1c4p-42,
        -0x1.35d71963580bap-42, 0x1.796aa2981fdbcp-42, -0x1.c6d8d86531d56p-44, -0x1.1f1bbd2926f16p-42,
        -0x1.d8894dbdff331p-42, 0x1.1d406db502403p-43, -0x1.552ce0ec3a295p-42, 0x1.fd32a3ab0a4b5p-42,
        -0x1.66cccab240e90p-45, 0x1.d3b7f711abd5cp-42, 0x1.ac9bca36fd02ep-44, 0x1.b3d7b0e65d2cep-46,
        -0x1.7f00af09dc1c7p-42, -0x1.f20203b3186a6p-43, -0x1.2642415d47384p-45, 0x1.fe43895d8ac46p-42,
        0x1.12b628e2d05d7p-42, -0x1.50e785694a8c6p-43, -0x1.1d4f639bb5cdfp-42, 0x1.5669df6a2b592p-43,
        0x1.f855b4987c5d5p-42, 0x1.a0331af2e6feap-43
    };
static double B[768],N1[256],N2[256],N3[256],N4[256],N5[256];   // as large as the three tables of 256 would be
static inline uint64_t u(double x){uint64_t b;memcpy(&b,&x,8);return b;} static inline double D(uint64_t b){double x;memcpy(&x,&b,8);return x;}
#define HEAD(J,S) if(__builtin_expect(!(x>=0x1p-1022)||!(x<INFINITY),0)) return log(x); uint64_t b=u(x)+0x96AAB00000000ull,j=(b>>S)&J; double k=D((b>>52)|0x4330000000000000ull)-4503599627371519.0
static inline double now(double x){ HEAD(127,45); double r=fma(D((b&0xFFFFFFFFFFFFFull)+0x3FE6955500000000ull),tableNear[j],-1.0),t=fma(k,0x1.62e42fefa38p-1,tableLog[j]),h=t+r,l=((t-h)+r)+fma(k,0x1.ef35793c7673p-45,tableLogRest[j]),z=r*r;
 double p=fma(z*z,fma(z,-0x1.000306aea1af2p-3,fma(r,0x1.2492491f07bc3p-3,-0x1.555555521020ap-3)),fma(z,fma(r,0x1.99999999999c8p-3,-0x1.0000000000007p-2),fma(r,0x1.5555555555555p-2,-0.5))); return h+fma(z,p,l);}
// the order of glibc, with two terms less and tables of 256
static inline double fresh(double x){ HEAD(255,44); double r=fma(D((b&0xFFFFFFFFFFFFFull)+0x3FE6955500000000ull),B[j*3],-1.0),t=fma(k,0x1.62e42fefa38p-1,B[j*3+1]),h=t+r,l=((t-h)+r)+fma(k,0x1.ef35793c7673p-45,B[j*3+2]),z=r*r;
 double q=fma(z,fma(r,-0x1.555555521020ap-3,0x1.99999999999c8p-3),fma(r,-0x1.0000000000007p-2,0x1.5555555555555p-2)); return h+fma(r*z,q,fma(z,-0.5,l));}
static inline double now2(double x){ HEAD(127,45); double r=fma(D((b&0xFFFFFFFFFFFFFull)+0x3FE6955500000000ull),tableNear[j],-1.0),t=k+tableLog2[j],a=r*0x1.71547652b82fep+0,h=t+a,l=((t-h)+a)+(fma(r,0x1.71547652b82fep+0,-a)+fma(r,0x1.777d0ffda0d24p-56,tableLog2Rest[j])),z=r*r;
 double p=fma(z*z,fma(z,-0x1.7158d3f406993p-3,fma(r,0x1.a617629faf646p-3,-0x1.ec709dbee86aap-3)),fma(z,fma(r,0x1.2776c50ef9c20p-2,-0x1.71547652b8308p-2),fma(r,0x1.ec709dc3a03fdp-2,-0x1.71547652b82fep-1))); return h+fma(z,p,l);}
static inline double fresh2(double x){ HEAD(255,44); double r=fma(D((b&0xFFFFFFFFFFFFFull)+0x3FE6955500000000ull),B[j*3],-1.0),t=k+B[j*3+1],a=r*0x1.71547652b82fep+0,h=t+a,l=((t-h)+a)+(fma(r,0x1.71547652b82fep+0,-a)+fma(r,0x1.777d0ffda0d24p-56,B[j*3+2])),z=r*r;
 double q=fma(z,fma(r,-0x1.ec709dbee86aap-3,0x1.2776c50ef9c20p-2),fma(r,-0x1.71547652b8308p-2,0x1.ec709dc3a03fdp-2)); return h+fma(r*z,q,fma(z,-0x1.71547652b82fep-1,l));}
// what waits for the long way round comes in last
static inline double late(double x){ HEAD(255,44); double r=fma(D((b&0xFFFFFFFFFFFFFull)+0x3FE6955500000000ull),N1[j],-1.0),t=fma(k,0x1.62e42fefa38p-1,N2[j]),h=t+r,l=((t-h)+r)+fma(k,0x1.ef35793c7673p-45,N3[j]),z=r*r;
 double q=fma(z,fma(r,-0x1.555555521020ap-3,0x1.99999999999c8p-3),fma(r,-0x1.0000000000007p-2,0x1.5555555555555p-2)); return h+(fma(r*z,q,z*-0.5)+l);}
// the same, and the polynomial from the top
static inline double top(double x){ HEAD(255,44); double r=fma(D((b&0xFFFFFFFFFFFFFull)+0x3FE6955500000000ull),N1[j],-1.0),t=fma(k,0x1.62e42fefa38p-1,N2[j]),h=t+r,l=((t-h)+r)+fma(k,0x1.ef35793c7673p-45,N3[j]),z=r*r;
 double q=fma(z,fma(z,-0x1.555555521020ap-3,fma(r,0x1.99999999999c8p-3,-0x1.0000000000007p-2)),fma(r,0x1.5555555555555p-2,-0.5)); return h+fma(z,q,l);}
static inline double late2(double x){ HEAD(255,44); double r=fma(D((b&0xFFFFFFFFFFFFFull)+0x3FE6955500000000ull),N1[j],-1.0),t=k+N4[j],a=r*0x1.71547652b82fep+0,h=t+a,l=((t-h)+a)+(fma(r,0x1.71547652b82fep+0,-a)+fma(r,0x1.777d0ffda0d24p-56,N5[j])),z=r*r;
 double q=fma(z,fma(r,-0x1.ec709dbee86aap-3,0x1.2776c50ef9c20p-2),fma(r,-0x1.71547652b8308p-2,0x1.ec709dc3a03fdp-2)); return h+(fma(r*z,q,z*-0x1.71547652b82fep-1)+l);}
static double T(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static int cmp(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return (x>y)-(x<y);}
#define RUN(n,f) {double v[101],w[101];for(int q=0;q<101;q++){for(int i=0;i<4096;i++)a[i]=exp((rand()/(double)RAND_MAX-.5)*20);double t=T();for(int i=0;i<4096;i++)o[i]=f(a[i]);__asm__ volatile(""::"r"(o):"memory");v[q]=T()-t;double c=1.5;t=T();for(int i=0;i<4096;i++)c=f(a[i]+c*0x1p-60);w[q]=T()-t;sink+=c+o[5];}qsort(v,101,8,cmp);qsort(w,101,8,cmp);printf("row %-10s array %6.2f ns  one after another %6.2f ns\n",n,v[50]/4096,w[50]/4096);}
int main(void){static double a[4096],o[4096];double sink=0;for(int i=0;i<256;i++){B[i*3]=tableNear[i/2];B[i*3+1]=tableLog[i/2];B[i*3+2]=tableLogRest[i/2];N1[i]=tableNear[i/2];N2[i]=tableLog[i/2];N3[i]=tableLogRest[i/2];N4[i]=tableLog2[i/2];N5[i]=tableLog2Rest[i/2];}
for(int k=0;k<2;k++){RUN("log C",log)RUN("log now",now)RUN("log fresh",fresh)RUN("log late",late)RUN("log top",top)RUN("log2 C",log2)RUN("log2 now",now2)RUN("log2 fresh",fresh2)RUN("log2 late",late2)}return sink==1;}
