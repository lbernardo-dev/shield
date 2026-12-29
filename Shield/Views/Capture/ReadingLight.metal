#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

static half darkness(half4 color) {
    return color.a * (1.0h - dot(color.rgb, half3(0.299h, 0.587h, 0.114h)));
}

/// A reading light: a thin lens goes down the page, and the lines of text it has just passed stay
/// marked for a moment, like a highlighter. `row` is the light's place on the page, in points.
[[ stitchable ]] half4 readingLight(float2 position, SwiftUI::Layer page, float row, half4 marker) {
    float below = row - position.y;

    // The glass bends the page a little on both sides of the light.
    float lens = exp(-(below * below) / 70.0);
    half4 color = page.sample(position + float2(0, -sign(below) * lens * 3.0));

    // There is text here if some ink is close by, mostly to the sides.
    half4 paper = page.sample(position);
    half ink = darkness(paper);
    for (int step = 1; step <= 3; step++) {
        float reach = float(step) * 3.5;
        half left = darkness(page.sample(position + float2(-reach, 0)));
        half right = darkness(page.sample(position + float2(reach, 0)));
        ink = max(ink, max(left, right));
    }
    ink = max(ink, max(darkness(page.sample(position + float2(0, 3))), darkness(page.sample(position + float2(0, -3)))));

    half trail = below > 0 ? half(exp(-below / 46.0)) : 0.0h;
    half mark = smoothstep(0.32h, 0.5h, ink) * trail;
    // Multiplied like a real marker, so the text under it stays readable.
    color.rgb = mix(color.rgb, color.rgb * marker.rgb, mark * 0.95h);

    half line = half(exp(-abs(below) / 1.1));
    half glow = half(exp(-abs(below) / 9.0)) * 0.35h;
    color.rgb = mix(color.rgb, marker.rgb, max(line, glow) * color.a);
    return color;
}
