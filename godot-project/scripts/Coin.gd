extends Node3D
class_name Coin

@export var coin_type: String = "coin"
@export var rotation_speed: float = 3.0
@export var float_amplitude: float = 0.3
@export var float_frequency: float = 3.0

var initial_y: float = 0.0
var time: float = 0.0
var is_collected: bool = false
var value: int = 10

# Signals
signal collected(coin_node: Node3D, collector: Node3D)

func _ready():
    initial_y = global_position.y
    setup_coin_type()

func setup_coin_type():
    match coin_type:
        "coin":
            value = 10
            setup_visuals(Color.GOLD, 0.4)
        "gem":
            value = 50
            setup_visuals(Color.CYAN, 0.6)
        "relic":
            value = 100
            setup_visuals(Color.PURPLE, 0.8)

func setup_visuals(color: Color, scale: float):
    var mesh_instance = get_node_or_null("MeshInstance3D")
    if not mesh_instance:
        return
    
    # Set scale
    mesh_instance.scale = Vector3.ONE * scale
    
    # Set material
    var material = StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = 0.8
    material.roughness = 0.2
    material.emission_enabled = true
    material.emission = color * 0.3
    
    mesh_instance.material_override = material

func _process(delta):
    if is_collected:
        return
    
    time += delta
    
    # Floating animation
    global_position.y = initial_y + sin(time * float_frequency) * float_amplitude
    
    # Rotation animation
    rotate_y(rotation_speed * delta)

func _on_area_entered(area: Area3D):
    if is_collected:
        return
    
    var collector = area.get_parent()
    if collector.is_in_group("player"):
        collect(collector)

func collect(collector: Node3D):
    is_collected = true
    collected.emit(self, collector)
    
    # Play collection effect
    play_collection_effect()
    
    # Remove after a short delay
    await get_tree().create_timer(0.1).timeout
    queue_free()

func play_collection_effect():
    # Create particle effect
    var particles = GPUParticles3D.new()
    add_child(particles)
    
    var particle_material = ParticleProcessMaterial.new()
    particle_material.direction = Vector3.UP
    particle_material.spread = 45.0
    particle_material.initial_velocity_min = 3.0
    particle_material.initial_velocity_max = 6.0
    particle_material.gravity = Vector3.DOWN * 3.0
    particle_material.lifetime = 0.8
    
    particles.process_material = particle_material
    particles.emitting = true
    particles.amount = 15
    
    # Set particle color based on coin type
    match coin_type:
        "coin":
            particle_material.color = Color.GOLD
        "gem":
            particle_material.color = Color.CYAN
        "relic":
            particle_material.color = Color.PURPLE
    
    # Auto-remove particles
    await get_tree().create_timer(1.5).timeout
    particles.queue_free()