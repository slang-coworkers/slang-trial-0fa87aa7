// Regression test: the `precise` qualifier must propagate `NoContraction` to the
// floating-point arithmetic flowing into an output not only when it is written on
// the local value (covered by precise-qualifier-nocontraction.slang), but also
// when it is written on the entry point's `out` parameter or on a struct field of
// the returned/output struct. DXC decorates the arithmetic in all three placements;
// slang used to miss the latter two because the qualifier is dropped by entry-point
// legalization (out parameter) and decorates a struct key rather than any
// function-body value (struct field).

//TEST:SIMPLE(filecheck=OUT_PARAM): -target spirv-asm -entry vertOutParam -stage vertex
//TEST:SIMPLE(filecheck=STRUCT_MEMBER): -target spirv-asm -entry vertStructMember -stage vertex
//TEST:SIMPLE(filecheck=LOCAL_CONTROL): -target spirv-asm -entry vertLocal -stage vertex

struct VSIn
{
    float3 pos    : POSITION;
    float3 scale  : SCALE;
    float3 offset : OFFSET;
};

// `precise` on the out parameter: `p` itself carries no qualifier, but the fmul/fadd
// feeding `outPos` must still be decorated.
[shader("vertex")]
void vertOutParam(VSIn input, out precise float4 outPos : SV_Position)
{
    float3 p = input.pos * input.scale + input.offset;
    outPos = float4(p, 1.0);
}
// The annotations section precedes the function body, so pin the decoration count
// first (exactly two: the multiply and the add), then the ops themselves.
//OUT_PARAM-COUNT-2: OpDecorate %{{[A-Za-z0-9_]+}} NoContraction
//OUT_PARAM-NOT: OpDecorate %{{.*}} NoContraction
//OUT_PARAM: OpFMul %v3float
//OUT_PARAM: OpFAdd %v3float

// `precise` on the output struct's field: same requirement.
struct VSOut
{
    precise float4 pos : SV_Position;
};

[shader("vertex")]
VSOut vertStructMember(VSIn input)
{
    VSOut o;
    float3 p = input.pos * input.scale + input.offset;
    o.pos = float4(p, 1.0);
    return o;
}
//STRUCT_MEMBER-COUNT-2: OpDecorate %{{[A-Za-z0-9_]+}} NoContraction
//STRUCT_MEMBER-NOT: OpDecorate %{{.*}} NoContraction
//STRUCT_MEMBER: OpFMul %v3float
//STRUCT_MEMBER: OpFAdd %v3float

// Control case: `precise` on the local, which already worked before this fix.
[shader("vertex")]
float4 vertLocal(VSIn input) : SV_Position
{
    precise float3 p = input.pos * input.scale + input.offset;
    return float4(p, 1.0);
}
//LOCAL_CONTROL-COUNT-2: OpDecorate %{{[A-Za-z0-9_]+}} NoContraction
//LOCAL_CONTROL-NOT: OpDecorate %{{.*}} NoContraction
//LOCAL_CONTROL: OpFMul %v3float
//LOCAL_CONTROL: OpFAdd %v3float
