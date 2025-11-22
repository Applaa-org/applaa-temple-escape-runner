extends Node3D
class_name PowerUp

@export var power_up_type: String = ""
@export var rotation_speed: float = 2.0
@export var float_amplitude: float = 0.5
@export var float_frequency: float = 2.0

var properties: Dictionary = {}
var initial_y: float = 0.0
var time: float = 0.0
var is_collected: bool = false

# Signals
signal collected(power_up_node: Node3D, collector: Node3D)

func _ready():
    initial_y = global_position.y

func setup(type: String, props: Dictionary):
    power_up_type = type
    properties = props
    
    # Set visual properties based on type
    setup_visuals()

func setup_visuals():
    var mesh_instance = get_node_or_null("MeshInstance3D")
    if not mesh_instance:
        return
    
    var material = StandardMaterial3D.new()
    
    match power_up_type:
        "magnet":
            material.albedo_color = Color.RED
        "shield":
            material.albedo_color = Color.CYAN
        "invincibility":
            material.albedo_color = Color.YELLOW
        "speed_boost":
            material.albedo_color = Color.GREEN
        "coin_multiplier":
            material.albedo_color = Color.MAGENTA
        "slow_motion":
            material.albedo_color = Color.BLUE
        "relic_vision":
            material.albedo_color = Color.PURPLE
        _:
            material.albedo_color = Color.WHITE
    
    material.emission_enabled = true
    material.emission = material.albedo_color * 0.5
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
    particle_material.spread = 30.0
    particle_material.initial_velocity_min = 2.0
    particle_material.initial_velocity_max = 4.0
    particle_material.gravity = Vector3.DOWN * 2.0
    particle_material.lifetime = 1.0
    
    particles.process_material = particle_material
    particles.emitting = true
    particles.amount = 20
    
    # Set particle color based on power-up type
    match power_up_type:
        "magnet":
            particle_material.color = Color.RED
        "shield":
            particle_material.color = Color.CYAN
        "invincibility":
            particle_material.color = Color.YELLOW
        "speed_boost":
            particle_material.color = Color.GREEN
        "coin_multiplier":
            particle_material.color = Color.MAGENTA
        "slow_motion":
            particle_material.color = Color.BLUE
        "relic_vision":
            particle_material.color = Color.PURPLE
    
    # Auto-remove particles
    await get_tree().create_timer(2.0).timeout
    particles.queue_free()