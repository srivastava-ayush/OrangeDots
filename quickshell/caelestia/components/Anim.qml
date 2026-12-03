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
        EmphasizedDecel
    }

    property int type: Anim.DefaultSpatial

    duration: {
        if (type === Anim.StandardAccel || type === Anim.StandardDecel || type === Anim.EmphasizedAccel || type === Anim.EmphasizedDecel)
            return Tokens.anim.durations.small;

        if (type < Anim.StandardSmall || type > Anim.SlowEffects)
            return Tokens.anim.durations.normal;

        if (type === Anim.FastSpatial)
            return Tokens.anim.durations.expressiveFastSpatial;
        if (type === Anim.DefaultSpatial)
            return Tokens.anim.durations.expressiveDefaultSpatial;
        if (type === Anim.SlowSpatial)
            return Tokens.anim.durations.expressiveSlowSpatial;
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
        if (type === Anim.StandardAccel)
            return Tokens.anim.standardAccel;
        if (type === Anim.StandardDecel)
            return Tokens.anim.standardDecel;
        if (type === Anim.EmphasizedAccel)
            return Tokens.anim.emphasizedAccel;
        if (type === Anim.EmphasizedDecel)
            return Tokens.anim.emphasizedDecel;

        if (type === Anim.FastSpatial)
            return Tokens.anim.expressiveFastSpatial;
        if (type === Anim.DefaultSpatial)
            return Tokens.anim.expressiveDefaultSpatial;
        if (type === Anim.SlowSpatial)
            return Tokens.anim.expressiveSlowSpatial;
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
