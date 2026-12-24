import Testing
@testable import MLXLLM

@Suite("GDN deferred fused-replay bound")
struct GDNDeferredReplayKeepTests {

    @Test("the default stays the shipped breakeven of 6")
    func defaultIsShippedSix() {
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue(nil) == 6)
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue("") == 6)
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue("   ") == 6)
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimit([:]) == 6)
        // the serving bound is the environment's bound, whatever it is
        #expect(Qwen4ExpGDNDeferred.maxFusedReplayKeep
            == Qwen4ExpGDNDeferred.fusedReplayKeepLimit())
        #expect(Qwen4ExpGDNDeferred.maxFusedReplayKeep >= 1)
        #expect(Qwen4ExpGDNDeferred.maxFusedReplayKeep
            <= Qwen4ExpGDNDeferred.hardCapFusedReplayKeep)
    }

    @Test("a positive override raises the bound and clamps to the hard cap")
    func overridesClamp() {
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue("12") == 12)
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue(" 24 ") == 24)
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue("1")
            == 1)
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue("1024")
            == Qwen4ExpGDNDeferred.hardCapFusedReplayKeep)
        let env = [Qwen4ExpGDNDeferred.thresholdKey: "12"]
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimit(env) == 12)
    }

    @Test("junk, zero and negatives fall back instead of disabling fusion")
    func junkFallsBack() {
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue("0") == 6)
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue("-3") == 6)
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue("abc") == 6)
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue("6abc") == 6)
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue("0x10") == 6)
        #expect(Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue("+") == 6)
    }

    @Test("the kill switches and the knob answer different questions")
    func knobIsNotAKillSwitch() {
        // DARKBLOOM_QWEN4_GDN_LAZY_FOLD=0 / _GDN_FUSED_REPLAY=0 stay the way to
        // turn the paths off; the knob only moves where the fused replay hands
        // over to a standalone fold, so "0" must not silently disable it.
        let zero = Qwen4ExpGDNDeferred.fusedReplayKeepLimitValue("0")
        #expect(zero == Qwen4ExpGDNDeferred.defaultFusedReplayKeep)
        #expect(zero >= 1)
    }
}
