"""
The keyword `ad_backend=` accepts both forms (control-toolbox/CTBase.jl#676):

- on a `Flow`, an ADTypes backend is routed as the `:ad_backend` option of the `:di`
  strategy (as before), and a ready-built strategy is used as the backend itself, provided
  its parameter matches `method`;
- on the getters of a system (`hamiltonian_vector_field`, `hamiltonian_gradient`, …), a
  strategy is used as it is and an ADTypes backend is wrapped in a CPU strategy.

All CPU-runnable: a GPU strategy is only built, never executed.
"""

module TestADBackendForms

using Test: Test
using CTBase: Exceptions
using CTBase: Strategies
using CTBase: Differentiation
using CTBase: Data
using CTBase: Traits
using CTFlows: Flows
using CTFlows: Systems
using ADTypes: ADTypes
using ForwardDiff: ForwardDiff
using DifferentiationInterface: DifferentiationInterface
using OrdinaryDiffEqTsit5

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

# ==============================================================================
# Problem data (module top-level, TST3)
# ==============================================================================

const ADT = ADTypes.AutoForwardDiff(; chunksize=1)
const DI = Differentiation.DifferentiationInterface
const CPU_STRATEGY = DI(; ad_backend=ADT)

# harmonic oscillator: x(t) = x0 cos t + p0 sin t, p(t) = p0 cos t - x0 sin t
const H = Data.Hamiltonian(
    (x, p) -> 0.5 * (x[1]^2 + p[1]^2); is_autonomous=true, is_variable=false
)
const HP = Data.PseudoHamiltonian(
    (x, p, u) -> p[1] * x[2] + p[2] * u - u^2 / 2; is_autonomous=true, is_variable=false
)
const LAW = Data.DynClosedLoop((x, p) -> p[2]; is_autonomous=true, is_variable=false)
_vf() = Data.VectorField(x -> -x; is_autonomous=true, is_variable=false)

function test_ad_backend_forms()
    Test.@testset "ad_backend= : strategy or ADTypes" verbose = VERBOSE showtiming =
        SHOWTIMING begin

        # ======================================================================
        # Unit: popping the strategy before routing
        # ======================================================================

        Test.@testset "Unit: _pop_backend_instance" begin
            b, rest = Flows._pop_backend_instance(
                Traits.WithAD, (; ad_backend=CPU_STRATEGY, reltol=1e-8)
            )
            Test.@test b === CPU_STRATEGY
            Test.@test rest == (; reltol=1e-8)

            # an ADTypes value stays in place, to be routed as the option
            b, rest = Flows._pop_backend_instance(Traits.WithAD, (; ad_backend=ADT))
            Test.@test b === nothing
            Test.@test rest == (; ad_backend=ADT)

            b, rest = Flows._pop_backend_instance(Traits.WithAD, (; reltol=1e-8))
            Test.@test b === nothing && rest == (; reltol=1e-8)

            # AD-free plan: never popped (ad_backend stays an unknown option)
            b, rest = Flows._pop_backend_instance(
                Traits.WithoutAD, (; ad_backend=CPU_STRATEGY)
            )
            Test.@test b === nothing && rest == (; ad_backend=CPU_STRATEGY)
        end

        Test.@testset "Unit: routing and components" begin
            routed = Flows._route_flow_options(Traits.WithAD, (; ad_backend=CPU_STRATEGY))
            Test.@test routed.backend_instance === CPU_STRATEGY
            comps = Flows._build_flow_components(Traits.WithAD, routed)
            Test.@test comps.backend === CPU_STRATEGY
            Test.@test Strategies.parameter(typeof(comps.integrator)) == Strategies.CPU

            # without a strategy, nothing changes
            routed = Flows._route_flow_options(Traits.WithAD, (; ad_backend=ADT))
            Test.@test !haskey(routed, :backend_instance)
            comps = Flows._build_flow_components(Traits.WithAD, routed)
            Test.@test Differentiation.ad_backend(comps.backend) === ADT
        end

        # ======================================================================
        # Integration: Flow with both forms
        # ======================================================================

        Test.@testset "Flow(h): both forms, same flow" begin
            f_adt = Flows.Flow(H; ad_backend=ADT)
            f_str = Flows.Flow(H; ad_backend=CPU_STRATEGY)
            Test.@test Systems.backend(Flows.system(f_str)) === CPU_STRATEGY
            Test.@test Differentiation.ad_backend(Systems.backend(Flows.system(f_adt))) ===
                ADT
            x0, p0, T = [1.0], [0.5], 1.0
            xa, pa = f_adt(0.0, x0, p0, T)
            xs, ps = f_str(0.0, x0, p0, T)
            Test.@test xs ≈ xa && ps ≈ pa
            Test.@test first(xs) ≈ x0[1] * cos(T) + p0[1] * sin(T) atol = 1e-6
        end

        Test.@testset "Flow(h̃, law): both forms, same flow" begin
            f_adt = Flows.Flow(HP, LAW; ad_backend=ADT)
            f_str = Flows.Flow(HP, LAW; ad_backend=CPU_STRATEGY)
            Test.@test Systems.backend(Flows.system(f_str)) === CPU_STRATEGY
            xa, pa = f_adt(0.0, [-1.0, 0.0], [12.0, 6.0], 1.0)
            xs, ps = f_str(0.0, [-1.0, 0.0], [12.0, 6.0], 1.0)
            Test.@test xs ≈ xa && ps ≈ pa
            Test.@test xs ≈ [0.0, 0.0] atol = 1e-6
        end

        Test.@testset "Flow(h; method=:gpu) with a GPU strategy (built, not run)" begin
            g = DI{Strategies.GPU}()
            f = Flows.Flow(H; ad_backend=g, method=:gpu)
            Test.@test Systems.backend(Flows.system(f)) === g
        end

        # ======================================================================
        # Errors
        # ======================================================================

        Test.@testset "Error: strategy and method on different devices" begin
            Test.@test_throws Exceptions.IncorrectArgument Flows.Flow(
                H; ad_backend=DI{Strategies.GPU}()
            )
            Test.@test_throws Exceptions.IncorrectArgument Flows.Flow(
                H; ad_backend=CPU_STRATEGY, method=:gpu
            )
            err = try
                Flows.Flow(H; ad_backend=DI{Strategies.GPU}())
            catch e
                e
            end
            Test.@test occursin("method=:gpu", sprint(showerror, err))
        end

        Test.@testset "Error: a flow without AD rejects ad_backend" begin
            Test.@test_throws Exceptions.IncorrectArgument Flows.Flow(
                _vf(); ad_backend=CPU_STRATEGY
            )
            Test.@test_throws Exceptions.IncorrectArgument Flows.Flow(_vf(); ad_backend=ADT)
        end

        # ======================================================================
        # Getters of a system
        # ======================================================================

        Test.@testset "Getters: both forms" begin
            hv_adt = Systems.hamiltonian_vector_field(H; ad_backend=ADT)
            hv_str = Systems.hamiltonian_vector_field(H; ad_backend=CPU_STRATEGY)
            Test.@test all(hv_adt([1.0], [2.0]) .≈ hv_str([1.0], [2.0]))
            Test.@test all(hv_adt([1.0], [2.0]) .≈ ([2.0], [-1.0]))

            f = Flows.Flow(H)
            sys = Flows.system(f)
            g_adt = Systems.hamiltonian_gradient(sys; ad_backend=ADT)
            g_str = Systems.hamiltonian_gradient(sys; ad_backend=CPU_STRATEGY)
            Test.@test all(
                g_adt(0.0, [1.0], [2.0], nothing) .≈ g_str(0.0, [1.0], [2.0], nothing)
            )

            fp = Flows.Flow(HP, LAW)
            sp = Flows.system(fp)
            pg_adt = Systems.pseudo_hamiltonian_gradient(sp; ad_backend=ADT)
            pg_str = Systems.pseudo_hamiltonian_gradient(sp; ad_backend=CPU_STRATEGY)
            args = (0.0, [-1.0, 0.0], [12.0, 6.0], 6.0, nothing)
            Test.@test all(pg_adt(args...) .≈ pg_str(args...))

            Test.@test_throws TypeError Systems.hamiltonian_vector_field(
                H; ad_backend=:forwarddiff
            )
        end
    end
end

end # module

test_ad_backend_forms() = TestADBackendForms.test_ad_backend_forms()
