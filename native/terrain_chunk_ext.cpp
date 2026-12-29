// native/terrain_chunk_ext.cpp
// C++ GDExtension Skeleton for High-Throughput Chunk Heightfield Streaming
#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <cmath>

namespace godot {

class TerrainChunkExt : public Node3D {
    GDCLASS(TerrainChunkExt, Node3D)

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("sample_height", "x", "z"), &TerrainChunkExt::sample_height);
    }

public:
    double sample_height(double x, double z) const {
        return std::sin(x * 0.025) * 4.5 + std::cos(z * 0.031) * 3.8;
    }
};

} // namespace godot
