#include <metal_stdlib>
#include <simd/simd.h>

using namespace metal;

struct GraphNodeGPU {
    packed_float3 position;
    packed_float3 velocity;
    float mass;
    uint node_id;
};

struct GraphEdgeGPU {
    uint source;
    uint target;
    float weight;
    float rest_length;
};

struct LayoutUniforms {
    float delta_time;
    float repulsion_strength;
    float attraction_strength;
    float damping;
    float center_gravity;
    uint node_count;
    uint edge_count;
};

kernel void force_directed_layout(
    device GraphNodeGPU* nodes [[buffer(0)]],
    const device GraphEdgeGPU* edges [[buffer(1)]],
    constant LayoutUniforms& uniforms [[buffer(2)]],
    uint id [[thread_position_in_grid]]
) {
    if (id >= uniforms.node_count) {
        return;
    }

    GraphNodeGPU current = nodes[id];
    float3 pos = float3(current.position);
    float3 vel = float3(current.velocity);
    float3 force = float3(0.0);

    // Coulomb repulsion between all node pairs
    for (uint i = 0; i < uniforms.node_count; ++i) {
        if (i == id) {
            continue;
        }
        float3 otherPos = float3(nodes[i].position);
        float3 delta = pos - otherPos;
        float distSq = max(dot(delta, delta), 0.0025);
        float invDist = rsqrt(distSq);
        float3 dir = delta * invDist;
        float mag = (uniforms.repulsion_strength * current.mass * nodes[i].mass) / distSq;
        force += dir * mag;
    }

    // Hooke spring attraction along connected edges
    for (uint e = 0; e < uniforms.edge_count; ++e) {
        GraphEdgeGPU edge = edges[e];
        if (edge.source == id || edge.target == id) {
            uint otherIndex = (edge.source == id) ? edge.target : edge.source;
            if (otherIndex < uniforms.node_count) {
                float3 delta = float3(nodes[otherIndex].position) - pos;
                float dist = max(length(delta), 0.001);
                float3 dir = delta / dist;
                float displacement = dist - edge.rest_length;
                force += dir * (uniforms.attraction_strength * max(edge.weight, 0.2) * displacement);
            }
        }
    }

    // Gentle center gravity keeps floating clusters centered in 3D space
    force -= pos * uniforms.center_gravity;

    vel = (vel + force * uniforms.delta_time) * uniforms.damping;
    pos += vel * uniforms.delta_time;

    current.position = packed_float3(pos);
    current.velocity = packed_float3(vel);
    nodes[id] = current;
}
