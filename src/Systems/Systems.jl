"""
    Systems

System types and contracts for CTFlows.

This module defines the `AbstractSystem` type and its required methods:
- `get_ip_rhs`: returns the in-place right-hand side function for integration
- `get_oop_rhs`: returns the out-of-place right-hand side function for integration
- `get_ip_rhs_augmented`: returns the augmented in-place right-hand side for Hamiltonian systems
- `dimensions`: returns dimensional information (state, costate, control, variable)
"""
module Systems

# 1. External-package imports (qualified, pollution-free)
using ADTypes: ADTypes
using DocStringExtensions: TYPEDEF, TYPEDSIGNATURES
using GPUArraysCore: GPUArraysCore
using CTBase: Core
using CTBase: Data
using CTBase: Differentiation
using CTBase: Exceptions
using CTBase: Traits

# ==============================================================================
# Internal sibling-submodule imports
# ==============================================================================

using ..Display: Display
using ..Configs: Configs

# ==============================================================================
# Include files
# ==============================================================================

include(joinpath(@__DIR__, "ode_parameters.jl"))
include(joinpath(@__DIR__, "defaults.jl"))
include(joinpath(@__DIR__, "coercion.jl"))
include(joinpath(@__DIR__, "abstract_system.jl"))
include(joinpath(@__DIR__, "rhs_functors.jl"))
include(joinpath(@__DIR__, "hvf_rhs_functors.jl"))
include(joinpath(@__DIR__, "hamiltonian_rhs_functors.jl"))
include(joinpath(@__DIR__, "pseudo_hamiltonian_rhs_functors.jl"))
include(joinpath(@__DIR__, "pseudo_hvf_rhs_functors.jl"))
include(joinpath(@__DIR__, "constrained_pseudo_hamiltonian_rhs_functors.jl"))
include(joinpath(@__DIR__, "vector_field_system.jl"))
include(joinpath(@__DIR__, "hamiltonian_vector_field_system.jl"))
include(joinpath(@__DIR__, "hamiltonian_system.jl"))
include(joinpath(@__DIR__, "pseudo_hamiltonian_system.jl"))
include(joinpath(@__DIR__, "pseudo_hamiltonian_vector_field_system.jl"))
include(joinpath(@__DIR__, "constrained_pseudo_hamiltonian_system.jl"))
include(joinpath(@__DIR__, "building.jl"))
include(joinpath(@__DIR__, "hamiltonian_getter.jl"))
include(joinpath(@__DIR__, "hamiltonian_getters_extra.jl"))
include(joinpath(@__DIR__, "accessor_errors.jl"))
include(joinpath(@__DIR__, "removed.jl"))

# ==============================================================================
# Module exports
# ==============================================================================

export ODEParameters, variable, __hvf_inplace
export AbstractSystem, AbstractStateSystem, AbstractHamiltonianSystem
export AbstractRHS, AbstractIPRHS, AbstractOoPRHS
export AbstractHVFRHS, AbstractIPHVFRHS, AbstractOoPHVFRHS
export AbstractHamRHS, AbstractIPHamRHS, AbstractOoPHamRHS
export AbstractPseudoHamRHS, AbstractIPPseudoHamRHS, AbstractOoPPseudoHamRHS
export PseudoHamIpRHS, PseudoHamOoPRHS, PseudoHamIpAugRHS
export AbstractPseudoHVFRHS, AbstractIPPseudoHVFRHS, AbstractOoPPseudoHVFRHS
export ConstrainedPseudoHamIpRHS, ConstrainedPseudoHamOoPRHS, ConstrainedPseudoHamIpAugRHS
export get_ip_rhs
export get_oop_rhs
export get_ip_rhs_augmented
export hamiltonian_vector_field, vector_field
export VectorFieldSystem
export HamiltonianVectorFieldSystem
export HamiltonianSystem
export PseudoHamiltonianSystem
# The accessors are the generic functions of CTBase.Data, extended here for the systems.
const hamiltonian = Data.hamiltonian
const pseudo_hamiltonian = Data.pseudo_hamiltonian
const control_law = Data.control_law
const multiplier = Data.multiplier

export PseudoHamiltonianVectorFieldSystem
export ConstrainedPseudoHamiltonianSystem
export build_system
export hamiltonian, backend
export pseudo_hamiltonian, control_law, multiplier
export hamiltonian_gradient, variable_gradient
export pseudo_hamiltonian_gradient, pseudo_variable_gradient
# removed names, kept to say what replaces them (#544)
export get_hamiltonian_gradient, get_variable_gradient
export get_pseudo_hamiltonian_gradient, get_pseudo_variable_gradient
export HamiltonianGradient, HamiltonianVariableGradient
export PseudoHamiltonianGradient, PseudoHamiltonianVariableGradient
export ConstrainedPseudoHamiltonianGradient, ConstrainedPseudoHamiltonianVariableGradient

end # module Systems
