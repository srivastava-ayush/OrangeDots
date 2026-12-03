import QtQuick
import Caelestia.Config

AnchorAnimation {
    enum Type {
        StandardSmall = 0,
        Standard,
        StandardLarge,
        StandardExtraLarge,
        EmphasizedSmall,
        Emphasized,
        EmphasizedLarge,
        EmphasizedExtraLarge,
        FastSpatial,
        DefaultSpatial,
        SlowSpatial,
        FastEffects,
        DefaultEffects,
        SlowEffects,
        // Asymmetric M3 variants: exits accelerate, entrances decelerate.
        // Appended so the existing numeric values stay stable.
        StandardAccel,
        StandardDecel,
        EmphasizedAccel,
        EmphasizedDecel,
        // macOS additions, appended for the same reason.
        BouncySpatial,
        EmphasizedDecelLarge
    }

    property int type: AnchorAnim.DefaultSpatial

    // Reduced motion keeps layout transitions but removes travel and bounce:
    // every spatial type falls back to the matching effects curve/duration.
    readonly property bool reducedMotion: GlobalConfig.appearance.anim.reducedMotion

    duration: {
        if (type === AnchorAnim.EmphasizedDecelLarge)
            return Tokens.anim.durations.emphasizedDecelLarge;

        if (type === AnchorAnim.BouncySpatial)
            return reducedMotion ? Tokens.anim.durations.expressiveDefaultEffects : Tokens.anim.durations.bouncySpatial;

        if (type === AnchorAnim.StandardAccel || type === AnchorAnim.StandardDecel
            || type === AnchorAnim.EmphasizedAccel || type === AnchorAnim.EmphasizedDecel)
            return Tokens.anim.durations.small;

        if (type < AnchorAnim.StandardSmall || type > AnchorAnim.SlowEffects)
            return Tokens.anim.durations.normal;

        if (type === AnchorAnim.FastSpatial)
            return reducedMotion ? Tokens.anim.durations.expressiveFastEffects : Tokens.anim.durations.expressiveFastSpatial;
        if (type === AnchorAnim.DefaultSpatial)
            return reducedMotion ? Tokens.anim.durations.expressiveDefaultEffects : Tokens.anim.durations.expressiveDefaultSpatial;
        if (type === AnchorAnim.SlowSpatial)
            return reducedMotion ? Tokens.anim.durations.expressiveSlowEffects : Tokens.anim.durations.expressiveSlowSpatial;
        if (type === AnchorAnim.FastEffects)
            return Tokens.anim.durations.expressiveFastEffects;
        if (type === AnchorAnim.DefaultEffects)
            return Tokens.anim.durations.expressiveDefaultEffects;
        if (type === AnchorAnim.SlowEffects)
            return Tokens.anim.durations.expressiveSlowEffects;

        const types = ["small", "normal", "large", "extraLarge"];
        // 0-3 are standard, 4-7 are emphasized; both use the graded durations.
        const idx = type % 4;
        return Tokens.anim.durations[types[idx]];
    }
    easing: {
        if (type === AnchorAnim.EmphasizedDecelLarge)
            return Tokens.anim.emphasizedDecel;

        if (type === AnchorAnim.BouncySpatial)
            return reducedMotion ? Tokens.anim.expressiveDefaultEffects : Tokens.anim.bouncySpatial;

        if (type === AnchorAnim.StandardAccel)
            return Tokens.anim.standardAccel;
        if (type === AnchorAnim.StandardDecel)
            return Tokens.anim.standardDecel;
        if (type === AnchorAnim.EmphasizedAccel)
            return Tokens.anim.emphasizedAccel;
        if (type === AnchorAnim.EmphasizedDecel)
            return Tokens.anim.emphasizedDecel;

        if (type === AnchorAnim.FastSpatial)
            return reducedMotion ? Tokens.anim.expressiveFastEffects : Tokens.anim.expressiveFastSpatial;
        if (type === AnchorAnim.DefaultSpatial)
            return reducedMotion ? Tokens.anim.expressiveDefaultEffects : Tokens.anim.expressiveDefaultSpatial;
        if (type === AnchorAnim.SlowSpatial)
            return reducedMotion ? Tokens.anim.expressiveSlowEffects : Tokens.anim.expressiveSlowSpatial;
        if (type === AnchorAnim.FastEffects)
            return Tokens.anim.expressiveFastEffects;
        if (type === AnchorAnim.DefaultEffects)
            return Tokens.anim.expressiveDefaultEffects;
        if (type === AnchorAnim.SlowEffects)
            return Tokens.anim.expressiveSlowEffects;

        if (type >= AnchorAnim.StandardSmall && type <= AnchorAnim.StandardExtraLarge)
            return Tokens.anim.standard;
        if (type >= AnchorAnim.EmphasizedSmall && type <= AnchorAnim.EmphasizedExtraLarge)
            return Tokens.anim.emphasized;

        return Tokens.anim.standard;
    }
}
