import QtQuick
import Caelestia.Config

NumberAnimation {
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

    property int type: Anim.DefaultSpatial

    // Reduced motion keeps layout transitions but removes travel and bounce:
    // every spatial type falls back to the matching effects curve/duration.
    readonly property bool reducedMotion: GlobalConfig.appearance.anim.reducedMotion

    duration: {
        if (type === Anim.EmphasizedDecelLarge)
            return Tokens.anim.durations.emphasizedDecelLarge;

        if (type === Anim.BouncySpatial)
            return reducedMotion ? Tokens.anim.durations.expressiveDefaultEffects : Tokens.anim.durations.bouncySpatial;

        if (type === Anim.StandardAccel || type === Anim.StandardDecel || type === Anim.EmphasizedAccel
            || type === Anim.EmphasizedDecel)
            return Tokens.anim.durations.small;

        if (type < Anim.StandardSmall || type > Anim.SlowEffects)
            return Tokens.anim.durations.normal;

        if (type === Anim.FastSpatial)
            return reducedMotion ? Tokens.anim.durations.expressiveFastEffects : Tokens.anim.durations.expressiveFastSpatial;
        if (type === Anim.DefaultSpatial)
            return reducedMotion ? Tokens.anim.durations.expressiveDefaultEffects : Tokens.anim.durations.expressiveDefaultSpatial;
        if (type === Anim.SlowSpatial)
            return reducedMotion ? Tokens.anim.durations.expressiveSlowEffects : Tokens.anim.durations.expressiveSlowSpatial;
        if (type === Anim.FastEffects)
            return Tokens.anim.durations.expressiveFastEffects;
        if (type === Anim.DefaultEffects)
            return Tokens.anim.durations.expressiveDefaultEffects;
        if (type === Anim.SlowEffects)
            return Tokens.anim.durations.expressiveSlowEffects;

        const types = ["small", "normal", "large", "extraLarge"];
        // 0-3 are standard, 4-7 are emphasized; both use the graded durations.
        const idx = type % 4;
        return Tokens.anim.durations[types[idx]];
    }
    easing: {
        if (type === Anim.EmphasizedDecelLarge)
            return Tokens.anim.emphasizedDecel;

        if (type === Anim.BouncySpatial)
            return reducedMotion ? Tokens.anim.expressiveDefaultEffects : Tokens.anim.bouncySpatial;

        if (type === Anim.StandardAccel)
            return Tokens.anim.standardAccel;
        if (type === Anim.StandardDecel)
            return Tokens.anim.standardDecel;
        if (type === Anim.EmphasizedAccel)
            return Tokens.anim.emphasizedAccel;
        if (type === Anim.EmphasizedDecel)
            return Tokens.anim.emphasizedDecel;

        if (type === Anim.FastSpatial)
            return reducedMotion ? Tokens.anim.expressiveFastEffects : Tokens.anim.expressiveFastSpatial;
        if (type === Anim.DefaultSpatial)
            return reducedMotion ? Tokens.anim.expressiveDefaultEffects : Tokens.anim.expressiveDefaultSpatial;
        if (type === Anim.SlowSpatial)
            return reducedMotion ? Tokens.anim.expressiveSlowEffects : Tokens.anim.expressiveSlowSpatial;
        if (type === Anim.FastEffects)
            return Tokens.anim.expressiveFastEffects;
        if (type === Anim.DefaultEffects)
            return Tokens.anim.expressiveDefaultEffects;
        if (type === Anim.SlowEffects)
            return Tokens.anim.expressiveSlowEffects;

        if (type >= Anim.EmphasizedSmall && type <= Anim.EmphasizedExtraLarge)
            return Tokens.anim.emphasized;
        return Tokens.anim.standard;
    }
}
