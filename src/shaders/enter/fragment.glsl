#define PI 3.14159265359
#define TWO_PI 6.28318530718
#define HALF_PI 1.57079632679


// FBM implementation from
// https://github.com/MaxBittker/glsl-fractal-brownian-noise

vec3 mod289(vec3 x) {
  return x - floor(x * (1.0 / 289.0)) * 289.0;
}

vec4 mod289(vec4 x) {
  return x - floor(x * (1.0 / 289.0)) * 289.0;
}

vec4 permute(vec4 x) {
     return mod289(((x*34.0)+1.0)*x);
}

vec4 taylorInvSqrt(vec4 r)
{
  return 1.79284291400159 - 0.85373472095314 * r;
}

float snoise(vec3 v)
  {
  const vec2  C = vec2(1.0/6.0, 1.0/3.0) ;
  const vec4  D = vec4(0.0, 0.5, 1.0, 2.0);

// First corner
  vec3 i  = floor(v + dot(v, C.yyy) );
  vec3 x0 =   v - i + dot(i, C.xxx) ;

// Other corners
  vec3 g = step(x0.yzx, x0.xyz);
  vec3 l = 1.0 - g;
  vec3 i1 = min( g.xyz, l.zxy );
  vec3 i2 = max( g.xyz, l.zxy );

  //   x0 = x0 - 0.0 + 0.0 * C.xxx;
  //   x1 = x0 - i1  + 1.0 * C.xxx;
  //   x2 = x0 - i2  + 2.0 * C.xxx;
  //   x3 = x0 - 1.0 + 3.0 * C.xxx;
  vec3 x1 = x0 - i1 + C.xxx;
  vec3 x2 = x0 - i2 + C.yyy; // 2.0*C.x = 1/3 = C.y
  vec3 x3 = x0 - D.yyy;      // -1.0+3.0*C.x = -0.5 = -D.y

// Permutations
  i = mod289(i);
  vec4 p = permute( permute( permute(
             i.z + vec4(0.0, i1.z, i2.z, 1.0 ))
           + i.y + vec4(0.0, i1.y, i2.y, 1.0 ))
           + i.x + vec4(0.0, i1.x, i2.x, 1.0 ));

// Gradients: 7x7 points over a square, mapped onto an octahedron.
// The ring size 17*17 = 289 is close to a multiple of 49 (49*6 = 294)
  float n_ = 0.142857142857; // 1.0/7.0
  vec3  ns = n_ * D.wyz - D.xzx;

  vec4 j = p - 49.0 * floor(p * ns.z * ns.z);  //  mod(p,7*7)

  vec4 x_ = floor(j * ns.z);
  vec4 y_ = floor(j - 7.0 * x_ );    // mod(j,N)

  vec4 x = x_ *ns.x + ns.yyyy;
  vec4 y = y_ *ns.x + ns.yyyy;
  vec4 h = 1.0 - abs(x) - abs(y);

  vec4 b0 = vec4( x.xy, y.xy );
  vec4 b1 = vec4( x.zw, y.zw );

  //vec4 s0 = vec4(lessThan(b0,0.0))*2.0 - 1.0;
  //vec4 s1 = vec4(lessThan(b1,0.0))*2.0 - 1.0;
  vec4 s0 = floor(b0)*2.0 + 1.0;
  vec4 s1 = floor(b1)*2.0 + 1.0;
  vec4 sh = -step(h, vec4(0.0));

  vec4 a0 = b0.xzyw + s0.xzyw*sh.xxyy ;
  vec4 a1 = b1.xzyw + s1.xzyw*sh.zzww ;

  vec3 p0 = vec3(a0.xy,h.x);
  vec3 p1 = vec3(a0.zw,h.y);
  vec3 p2 = vec3(a1.xy,h.z);
  vec3 p3 = vec3(a1.zw,h.w);

//Normalise gradients
  vec4 norm = taylorInvSqrt(vec4(dot(p0,p0), dot(p1,p1), dot(p2, p2), dot(p3,p3)));
  p0 *= norm.x;
  p1 *= norm.y;
  p2 *= norm.z;
  p3 *= norm.w;

// Mix final noise value
  vec4 m = max(0.6 - vec4(dot(x0,x0), dot(x1,x1), dot(x2,x2), dot(x3,x3)), 0.0);
  m = m * m;
  return 42.0 * dot( m*m, vec4( dot(p0,x0), dot(p1,x1),
                                dot(p2,x2), dot(p3,x3) ) );
  }



float fbm3d(vec3 x, const in int it) {
    float v = 0.0;
    float a = 0.5;
    vec3 shift = vec3(100);

    
    for (int i = 0; i < 32; ++i) {
        if(i<it) {
            v += a * snoise(x);
            x = x * 2.0 + shift;
            a *= 0.5;
        }
    }
    return v;
}

uniform sampler2D u_screenTexture;
uniform vec2 u_resolution;

uniform float uTime;

varying vec2 vUv;

void main()
{
    // --- 1. Coordinates and Base Distance ---
    vec2 aUv = vUv - 0.5;
    float portalDist = length(aUv); 
    vec2 st = vec2(portalDist * 1.7, atan( aUv.y, aUv.x));
    st.y += st.x * 1.1;
        
    // --- 2. Edge Noise Calculation ---
    vec3 edgeNoiseInput = vec3(st.y * 5.0, st.x, uTime * 0.4); 
    float edgeNoise = fbm3d(edgeNoiseInput, 3);
    
    // --- 3. Noisy Distance ---
    float noisyEdgeStrength = 0.1; 
    float noisyDist = portalDist + edgeNoise * noisyEdgeStrength;

    // --- 4. Warp Noise ---
    float x = fbm3d( vec3( sin( st.y ), cos( st.y ), pow( st.x, .3 ) + uTime * .1), 3 );
    float y = fbm3d( vec3( cos( 1. - st.y ), sin( 1. - st.y ), pow( st.x, .5 ) + uTime * .1), 4 );
    
    // --- 5. Warp Offset & Mask ---
    float warpMask = 1.0 - smoothstep(0.40, 0.45, noisyDist); 
    float warpStrength = 0.1; 
    vec2 warpOffset = vec2(x, y) * warpStrength * warpMask;

    // --- 6. Screen Sampling ---
    vec2 screenUv = gl_FragCoord.xy / u_resolution.xy;
    vec4 background = texture2D(u_screenTexture, screenUv + warpOffset);

    // --- 7. Portal Alpha Mask ---
    // This soft edge is correct
    float portalMask = 1.0 - smoothstep(0.45, 0.5, noisyDist); 
    
    if (portalMask < 0.01) {
        discard;
    }

    // --- 8. MODIFIED: Glow Calculations ---
    
    // 'r' noise is based on the *clean* distance, which is fine for the swirl
    float r = fbm3d( vec3(x, y, st.x + uTime * .3 ), 5);
    r = fbm3d(vec3(r - x, r - y, r + uTime * .3), 6);
    
    // 'c' (color) must be based on the *noisy* distance
    // This makes the color follow the noisy edge
    float noisy_st_x = noisyDist * 1.7;
    float c = ( r + noisy_st_x * 5.0 ) / 6.0;
    
    // *** THE FIX IS HERE ***
    // New smoothstep ranges to preserve the blue/cyan color
    vec3 baseGlow = vec3(
        smoothstep( 0.5, 0.7, c ),  // Red now starts at 0.5 and ends at 0.7
        smoothstep( 0.15, 0.55, c ), // Green (unchanged)
        smoothstep( 0.1, 0.55, c )  // Blue (unchanged)
    );
    
    // --- 9. Final Color (Simplified) ---
    // We remove all the extra amplification.
    // The 'c' calculation already makes the edge brighter.
    vec3 finalColor = background.rgb + baseGlow;

    // --- 10. Premultiply and Output ---
    gl_FragColor = vec4(finalColor * portalMask, portalMask);
}