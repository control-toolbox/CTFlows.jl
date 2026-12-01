# Optimal control

```@meta
CurrentModule = CTFlows
```

`Flows.Flow` accepts an **optimal control problem** —
a [`CTModels.Models.Model`](@extref CTModels.Models.Model) — and builds the flow of
the associated Hamiltonian system directly from the problem structure. The result is
an `OptimalControlFlow`: point calls behave like a `HamiltonianFlow`, while
trajectory calls return a full
[`CTModels.Solutions.Solution`](@extref CTModels.Solutions.Solution).

```@setup flows_ocp
using CTFlows
using CTModels
using CTFlows: Flows
using CTFlows: Systems
using CTBase: Traits
using OrdinaryDiffEqTsit5: OrdinaryDiffEqTsit5
using DifferentiationInterface: DifferentiationInterface
using ForwardDiff: ForwardDiff
```

---

## Control-free problems

The no-law constructor `Flow(ocp)` dispatches on the problem's
[`CTBase.Traits.ControlDependence`](@extref) trait:

- **Control-free** (`ControlFree`): the pseudo-Hamiltonian reduces to
  ``H(t, x, p, v) = p \cdot f(t, x, v) + s\,p^0\, \ell(t, x, v)`` (with
  ``p^0 = -1`` and ``s = 1`` for `:min`, ``s = -1`` for `:max`). The state
  equation ``\dot{x} = \partial_p H = f`` is computed **exactly** — no AD — and
  only ``\dot{p} = -\partial_x H`` uses automatic differentiation.
- **With control** (`WithControl`): a `PreconditionError` is thrown. Use
  `Flow(ocp, law)` to pass a control law — see
  [Control laws](control_laws.md).

---

## Building the flow

Define a control-free problem with the CTModels building API
(the exponential dynamics ``\dot{x} = \lambda x`` with a Mayer cost):

```@example flows_ocp
λ = 2.0

pre = CTModels.Building.PreModel()
CTModels.Building.time_dependence!(pre; autonomous=true)
CTModels.Building.time!(pre; t0=0.0, tf=1.0)
CTModels.Building.state!(pre, 1)
CTModels.Building.dynamics!(pre, (r, t, x, u, v) -> (r[1] = λ * x; nothing))
CTModels.Building.objective!(pre, :min; mayer=(x0, xf, v) -> xf)
ocp = CTModels.Building.build(pre)
nothing # hide
```

Then hand it to `Flows.Flow`:

```@example flows_ocp
f = Flows.Flow(ocp; reltol=1e-10, abstol=1e-10)
```

Keyword options are routed exactly as for `Flow(h::Data.AbstractHamiltonian)`:
integrator options (`reltol`, `abstol`, `alg`, …) go to the SciML strategy, AD
options (`ad_backend`) to the DifferentiationInterface strategy. `ad_backend` also takes a
ready-built strategy, such as `Differentiation.DifferentiationInterface(; ad_backend=…)`:
the flow then uses it as its backend, and its parameter (`CPU` or `GPU`) must match the
`method` of the flow (see [GPU flows](gpu.md)).

---

## Point calls — Hamiltonian semantics

Point evaluation delegates to the inner `HamiltonianFlow` and returns the final
state–costate pair. For ``\dot{x} = \lambda x`` the costate satisfies
``\dot{p} = -\lambda p``:

```@repl flows_ocp
x0, p0 = 1.0, 1.0;
xf, pf = f(0.0, x0, p0, 1.0);
xf   # ≈ exp(λ)
pf   # ≈ exp(-λ)
```

The `variable`, `variable_costate` and `unsafe` keywords work as for any
Hamiltonian flow — see [Integrating](integrating.md).

---

## The cost multiplier `p0`

`Flow(ocp)` and `Flow(ocp, law)` take the keyword `p0`, the multiplier ``p^0`` of the cost in
the Hamiltonian ``H = p \cdot f + p^0\, \ell``. It is maximised (convention `SGN4`): by
default ``p^0 = -1`` for a minimisation and ``+1`` for a maximisation (the normal case),
and `p0 = 0` is the **abnormal** case, where the cost does not enter. Any value of the
sign of the criterion is accepted; a value of the other sign throws an `IncorrectArgument`.
The flows of an abnormal extremal are built with the same call:

```@example flows_ocp
pre_l = CTModels.Building.PreModel()
CTModels.Building.time_dependence!(pre_l; autonomous=true)
CTModels.Building.time!(pre_l; t0=0.0, tf=1.0)
CTModels.Building.state!(pre_l, 1)
CTModels.Building.dynamics!(pre_l, (r, t, x, u, v) -> (r[1] = -x; nothing))
CTModels.Building.objective!(pre_l, :min; lagrange=(t, x, u, v) -> x^2 / 2)
ocp_l = CTModels.Building.build(pre_l)

f_normal = Flows.Flow(ocp_l; reltol=1e-10, abstol=1e-10)
f_abnormal = Flows.Flow(ocp_l; p0=0, reltol=1e-10, abstol=1e-10)
H_normal = Flows.system(f_normal) |> Systems.hamiltonian
H_abnormal = Flows.system(f_abnormal) |> Systems.hamiltonian
H_normal(0.0, 1.0, 2.0, nothing), H_abnormal(0.0, 1.0, 2.0, nothing)
```

On a flow with a control law, `p0` enters the pseudo-Hamiltonian in the same way, in both
`hamiltonian_type` modes. The same value is given to the getters of the model,
`CTModels.Models.pseudo_hamiltonian(ocp; p0)` and `CTModels.Models.hamiltonian(ocp; p0)`.

---

## Free times

A free ``t_0`` or ``t_f`` is passed as (a component of) the `variable`; `t1` in
`f(t0, x0, p0, t1; variable=v)` stays the **evaluation time**, independent of `v`. With
`variable_costate=true`, the augmented costate starts at ``p_v(t_0) = 0``, and the
transversality conditions are written with `H = CTFlows.Systems.hamiltonian(f)`:

```math
p_{t_0}(t_f) = -H(t_0, x_0, p_0, v), \qquad p_{t_f}(t_f) = H(t_f, x_f, p_f, v).
```

See [Integrating § Free times](integrating.md#Free-times) for the derivation, and
`test/suite/flows/test_variable_costate_free_time.jl` for shooting residuals with a free
``t_0``, a free ``t_f``, and both.

---

## Trajectory calls — a `CTModels.Solution`

A trajectory call integrates the Hamiltonian system **and** assembles a complete
[`CTModels.Solutions.Solution`](@extref CTModels.Solutions.Solution): state and
costate interpolants, an empty control (the problem is control-free), and the
objective value (Mayer, Lagrange, or Bolza — a Lagrange cost is integrated with the
same integrator).

```@example flows_ocp
sol = f((0.0, 1.0), x0, p0)
```

Use the standard CTModels accessors on the result:

```@repl flows_ocp
CTModels.Components.objective(sol)    # ≈ exp(λ)
CTModels.Components.state(sol)(0.5)   # x(0.5) ≈ exp(λ/2)
CTModels.Components.costate(sol)(0.5) # p(0.5) ≈ exp(-λ/2)
```

Because the result is a `CTModels.Solution`, it plots directly once `Plots` is loaded —
state and costate on a shared time axis (the control panel is empty, the problem being
control-free):

```@setup flows_ocp
using Plots
```

```@example flows_ocp
plot(sol)
```

---

## Basic flow — no costate (direct shooting)

For a **control-free** OCP, `Flow(ocp)` also exposes a **state-only** call, with no
costate — the direct-shooting use case. Same `f` object,
dispatched on arity (3 positional arguments instead of 4):

```@repl flows_ocp
xf_basic = f(0.0, x0, 1.0)
xf_basic ≈ xf
```

A trajectory call returns a
[`StateFlowTrajectory`](@ref CTFlows.Trajectories.StateFlowTrajectory) with `law =
nothing`: state and objective are available, but the flow carries neither a control nor
a costate, so `control`/`costate` raise a `PreconditionError`:

```@example flows_ocp
sol_basic = f((0.0, 1.0), x0)
```

```@repl flows_ocp
using CTFlows: Trajectories
Trajectories.state(sol_basic)(0.5)
Trajectories.objective(sol_basic)   # ≈ exp(λ)
```

`Flow(ocp, law)` has no such basic call when `law` is `DynClosedLoop`: its dynamics
depend on the costate `p(t)`, so `f(t0, x0, tf)` raises a `PreconditionError`
suggesting `f(t0, x0, p0, tf)` instead. For an `OpenLoop`/`ClosedLoop` law, the
state-only equivalent already exists as the
[`ControlledFlow`](@ref CTFlows.Flows.ControlledFlow) returned by `Flow(ocp, law)` —
see [Control laws](control_laws.md).

---

## Inspecting the wrapper

`OptimalControlFlow` is a thin `AbstractFlow` wrapper around the inner
`HamiltonianFlow`. It also holds the OCP (to rebuild a `CTModels.Solution` and its
objective), the control law (`nothing` for a control-free problem) and the state flow used
by the state-only call:

```@repl flows_ocp
Flows.system(f) isa CTFlows.Systems.HamiltonianSystem
Traits.time_dependence(f)
```

---

## See also

- [`CTFlows.Flows.OptimalControlFlow`](@ref) — the wrapper type.
- [`CTFlows.Flows.Flow`](@ref) — the constructor family, including `Flow(ocp)`.
- [`CTModels.Solutions.Solution`](@extref), [`CTModels.Components.objective`](@extref) — the trajectory-call result and its accessors.
- [Control laws](control_laws.md) — `Flow(ocp, law)` for with-control problems.
- [Constrained flows](constrained.md) — `constraint`/`multiplier` path-constraint terms.
- [Building a flow](building_a_flow.md) — AD-backed Hamiltonian flows.
