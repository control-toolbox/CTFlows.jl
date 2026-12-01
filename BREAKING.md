# Breaking Changes

This file lists breaking and near-breaking changes in CTFlows.jl since the last
stable baseline, [0.8.23](CHANGELOG.md#0823---2026-04-06).

## Non-breaking note (0.20.2)

- **The curves of a trajectory are thicker by default**: they are drawn with a width of 2, as in CTModels, instead of the default of the backend (1 with Plots, 1.5 with Makie). The width is a default of the case layer, given to the `defaults` of the panels and not to their style, so `plot(sol; linewidth=3)` overrides it and `state_style=(linewidth=4,)` overrides both, with Plots and with Makie. **No breaking change**: no public signature, type or name changed, and a figure that sets its own width is unchanged; no migration required. A figure that relied on the width of the backend now has a width of 2: pass `linewidth=1` to `plot` to get the old width back with Plots.
- **Requires CTBase 0.30.16**, for the `defaults` of `Plotting.Panel` and the precedence rule shared by the backends ([CTBase#672](https://github.com/control-toolbox/CTBase.jl/issues/672)).
- **`ad_backend=` takes both forms** ([CTBase#676](https://github.com/control-toolbox/CTBase.jl/issues/676)): a `Flow` accepts a ready-built AD backend strategy, used as its backend, and the getters of a system accept an ADTypes value, wrapped in a CPU strategy. **No breaking change**: these calls raised an error before; every call that worked gives the same result. The compat on CTBase requires `0.30.17`; no migration required.
- **Line width of the curves of a trajectory**: see the CHANGELOG entry (CTBase#672). **No breaking change**.

## Non-breaking note (0.20.1)

- **Documentation only**: the `@extref` links to `pseudo_hamiltonian` resolve in the published
  inventories. **No breaking change**; no migration required.

## [0.20.0] - 2026-11-26

- **A trajectory integrated backward is returned in increasing time**
  ([#547](https://github.com/control-toolbox/CTFlows.jl/issues/547)), single-phase or
  multi-phase, and the objective of a backward OCP-flow trajectory is the cost of the arc over
  `[tf, t0]` (it had the wrong sign, and the Mayer term swapped arguments).

  ```julia
  # Before
  times(flow((1.0, 0.0), x1))   # [1.0, …, 0.0]

  # After
  times(flow((1.0, 0.0), x1))   # [0.0, …, 1.0]
  ```

- **The accessors of a flow have no `get_` prefix, and a flow and its solution share the
  switching functions** ([#544](https://github.com/control-toolbox/CTFlows.jl/issues/544)).
  The gradient accessors and `get_flows`, `get_jumps` lose the prefix (`phase_flows` for the
  flows); `get_switching_times` and `get_labels` become `switching_times` and `phase_labels`,
  the functions of `CTModels.Solutions`; the indexed forms `get_flow`, `get_switching_time`,
  `get_jump` are removed. The old names throw a `PreconditionError` that names the replacement.

  ```julia
  # Before
  Systems.get_hamiltonian_gradient(f)
  MultiPhase.get_switching_times(f), MultiPhase.get_labels(f), MultiPhase.get_flow(f, 1)

  # After
  Systems.hamiltonian_gradient(f)
  MultiPhase.switching_times(f), MultiPhase.phase_labels(f), MultiPhase.phase_flows(f)[1]
  ```
  
- **`Flow(ocp, law; multipliers=:label => μ)` replaces `constraint=` and `multiplier=`**
  ([#543](https://github.com/control-toolbox/CTFlows.jl/issues/543)). A constraint and its
  multiplier are given together, as a pair, with the containers of
  `CTModels.Models.hamiltonian(ocp, u; multipliers)` (a `Pair`, a tuple or vector of pairs, a
  `NamedTuple`, a `Dict`). The old keywords raise an `IncorrectArgument` with the rewrite.

  ```julia
  # Before
  Flow(ocp, u; constraint=:c, multiplier=μ)
  Flow(ocp, u; constraint=(:a, :b), multiplier=(μa, μb))

  # After
  Flow(ocp, u; multipliers=:c => μ)
  Flow(ocp, u; multipliers=(:a => μa, :b => μb))
  ```

- **Not breaking**: tests and documentation only, the three-arc example of issue #440 starts from
  the exact initial costate `p(0) = -0.99`. No API change, no migration required.

## [0.19.0] - 2026-11-25

Breaking changes of the model-level Hamiltonians and of the dual convention
([#531](https://github.com/control-toolbox/CTFlows.jl/issues/531),
[CTModels#536](https://github.com/control-toolbox/CTModels.jl/issues/536)). `label => side`
and the constrained pseudo-Hamiltonian of a flow were released in 0.18.3 and 0.18.4, so these
changes are breaking by `REL1`: the next version is `0.19.0`.

- **The multiplier of a labelled constraint is the dual of the solution.** In
  `Flow(ocp, law; constraint=:label, multiplier=y)`, `y` follows the dual convention
  (`SGN1`–`SGN6`): `y ≥ 0` on a one-sided row, the sign of `y` giving the active side of a
  two-sided or equality row. A state box or a control box is accepted by label, like a path
  constraint. **Migration:** `label` alone, with `y = μ`, for a one-sided row; on a two-sided row
  the former `label => :lower` becomes `label` with `y = -μ`, and `label => :upper` becomes
  `label` with `y = μ`. `label => side` is removed and raises an `IncorrectArgument` that says so.
  A constraint given as a function `g ≥ 0` keeps `μ ≥ 0`; its duals are not placed in the
  solution.

  ```julia
  # Before
  Flow(ocp, law; constraint=:c, multiplier=μ)               # one-sided row
  Flow(ocp, law; constraint=:c => :lower, multiplier=μ)     # two-sided, lower side active
  Flow(ocp, law; constraint=:c => :upper, multiplier=μ)     # two-sided, upper side active

  # After
  Flow(ocp, law; constraint=:c, multiplier=μ)               # one-sided row: unchanged
  Flow(ocp, law; constraint=:c, multiplier=(x, p) -> -μ(x, p))
  Flow(ocp, law; constraint=:c, multiplier=μ)
  ```

- **The constrained pseudo-Hamiltonian of a flow takes the multiplier as an argument.**
  `Systems.pseudo_hamiltonian(f)` of a constrained flow is a
  `CTBase.Data.ConstrainedPseudoHamiltonian`, `H(x, p, u, μ)`, in both modes, instead of a
  pseudo-Hamiltonian `H(x, p, u)`: with the multiplier law inside in `:total` mode, and
  without the term of the constraint in `:partial` mode. **Migration:**

  ```julia
  # Before
  H = Systems.pseudo_hamiltonian(f)
  H(x, p, u)               # :total: H̃ + μ·g;  :partial: H̃ only

  # After
  H = Systems.pseudo_hamiltonian(f)
  H(x, p, u, μ(x, p))      # H̃ + μ·g, in both modes
  H(x, p, u, 0.0)          # H̃ only (the term of the constraint vanishes at μ = 0)
  ```

- **`Systems.FrozenConstrainedPseudoHamiltonian` is removed.** It is replaced by
  `CTBase.Data.freeze_multiplier` applied to a `CTBase.Data.ConstrainedPseudoHamiltonian`: the
  multiplier is frozen, so that the gradient primitives of `CTBase.Differentiation` take the
  partial derivatives of the maximum principle. **Migration:**

  ```julia
  # Before
  hc = Systems.FrozenConstrainedPseudoHamiltonian(h̃, g, μ_)    # H̃ + μ_·g, μ_ a value
  hc(t, x, p, u, v)

  # After (autonomous, fixed: use the natural arity of the traits of h̃)
  H = Data.ConstrainedPseudoHamiltonian((x, p, u, μ) -> h̃(x, p, u) + sum(μ .* g(x, u)))
  hc = Data.freeze_multiplier(H, μ_)
  hc(t, x, p, u, v)                                           # same value, same derivatives
  ```
- **The solution carries the duals by label**: the adjoined labels give `y`, the other path
  labels give `0`, the other boxes stay unknown.
- **`get_pseudo_hamiltonian_gradient` and `get_pseudo_variable_gradient` on a constrained
  flow** return gradients that take the multiplier as an argument, `(t, x, p, u, μ, v)`.
  Before, they threw an error. `:total` and `:partial` return the same accessor objects.
- **`Systems.hamiltonian`, `pseudo_hamiltonian`, `control_law` and `multiplier`** are the
  generic functions of `CTBase.Data` (`Systems.f === Data.f`); code that called them on a
  system is unchanged. `multiplier` is new in the `Systems` exports.
- **New keyword `p0`** in `Flow(ocp)` and `Flow(ocp, law)`: no change without it.
- **Requires CTBase 0.30.15 and CTModels 0.21.3** (the model-level Hamiltonian getters and
  the constrained pseudo-Hamiltonian type).

## Non-breaking note (0.19.1)

- **Documentation only**: the `@extref` links of the docstrings resolve in the published
  inventories. **No breaking change**; no migration required.

## Non-breaking note (0.19.0)

- **A `SolverFailure` from a flow call names the call and suggests `unsafe=true`**
  ([#523](https://github.com/control-toolbox/CTFlows.jl/issues/523)): with `unsafe=false`,
  the failure of the integration of a flow call is raised again with the call (and, for a
  multi-phase flow, the phase) in its `context`, and its `suggestion` ends with the one to call
  the flow with `unsafe=true`. **No breaking change**: the type, `msg` and `retcode` of the
  error are unchanged; a code that compared its `context` or `suggestion` with the text of
  the integrator should match a part of it. No migration required.
- **Documentation only**: the pin of ct-conventions. **No breaking change**; no migration required.

## Non-breaking note (0.18.4)

- **A multi-phase flow stops when a phase stops before its switching time**
  ([#526](https://github.com/control-toolbox/CTFlows.jl/issues/526)): after a `terminate!`
  callback (or a failure with `unsafe=true`) in a phase, the following phases are not
  integrated, no jump is applied, the trajectory ends at the stop time and the point call
  returns the state there. Before, the next phase started from the stop state at the requested
  switching time and the result was wrong. **No breaking change**: a flow whose phases reach
  their switching times is unchanged. No migration required.
- **Documentation and CI only**: the `Release` caller and the pins of ct-conventions and ct-agents. **No breaking change**; no migration required.
- **The generated output grid ends at the time the solver reached**
  ([#524](https://github.com/control-toolbox/CTFlows.jl/issues/524)): after an early stop
  (a `terminate!` callback, a blow-up with `unsafe=true`), `time_grid(sol)[end]` and
  `Integrators.times(traj)[end]` are the stop time, not the requested final time. A code that
  read the requested final time from the grid should read it from the call. **No breaking
  change**: a call that reaches its final time is unchanged. No migration required.

## 0.18.3

No breaking change by the `REL1` rule; near-breaking notes:

- **New field in `OptimalControlFlow`** (`duals`, the path duals of the flow,
  [#472](https://github.com/control-toolbox/CTFlows.jl/issues/472)): code that builds it
  with its default positional constructor must pass it (`nothing` for none); the keyword
  constructor `OptimalControlFlow(flow, ocp, law; duals=…)` defaults it.
- **The solution of `Flow(ocp, law)` carries duals** when the problem has path constraints
  and every constraint of the flow is given by its label (zeros for an unconstrained flow):
  `has_duals(sol)` is `true` and `plot(sol)` draws the dual panel. Before, a flow solution
  had no dual. A flow with a constraint given as a function warns once when it is built.

## 0.18.2

No breaking change by the `REL1` rule; the entries below are near-breaking behaviour changes.

- **A switching time appears once in the time grid of a multi-phase trajectory**
  ([#443](https://github.com/control-toolbox/CTFlows.jl/issues/443)): with `grid=nothing`,
  the grid of a multi-phase trajectory (and of its `CTModels.Solution`) concatenated the
  phase grids, so each switching time appeared twice; it now appears once (CTSolvers
  `PiecewiseIntegrationResult`). Both copies returned the same value, and the `Solution`
  rejects a repeated time (CTModels 0.20). The value after a jump, which the duplicate
  never gave, is read with `Trajectories.right_limit` / `CTModels.right_limit`. Code that
  counted the duplicate must expect `n − 1` fewer times for `n` phases.
- **Control at a switching time** ([#443](https://github.com/control-toolbox/CTFlows.jl/issues/443)):
  `control(sol)(tᵢ)` at an exact switching time now uses the law of the phase that ends at
  `tᵢ` (left limit), instead of the law of the next phase evaluated before the jump. The
  value at a single time changes; integrals (objective) are unchanged. Use
  `right_limit(sol, :control, i)` for the value after the switch.
- **New field in `Flow`, `ControlledFlow` and `OptimalControlFlow`** (`label`): code that
  builds these types with their default positional constructor must pass the label
  (`""` for none); `Flow(system, integrator)`, `StateFlow`, `HamiltonianFlow`,
  `ControlledFlow(flow, ocp, law)` and `OptimalControlFlow(flow, ocp, law)` are unchanged.

- **Default output grid of a trajectory call** ([#446](https://github.com/control-toolbox/CTFlows.jl/issues/446)):
  a top-level trajectory call on a time span `(t0, tf)` that sets no output grid (no
  `saveat`, grid of times or `grid=`) now returns an `AdaptiveGrid(250)` when the
  integration is dense and the solver returns fewer than 250 times; with 250 times or
  more it is unchanged. The default `time_grid` / `Integrators.times` of such a call is
  therefore no longer the list of solver steps (and a switching time of a multi-phase
  flow appears once instead of twice). Pass `grid=nothing` to get the solver steps back.
  `SciMLProblemFlow`, point calls, `dense=false` and the internal calls (the inner flow
  of a decorator, the phases of a multi-phase flow) are unchanged. Code that counts the
  solver steps or relies on a duplicated switching time must use `grid=nothing`.
- **`method=:gpu` refuses host arrays** ([#436](https://github.com/control-toolbox/CTFlows.jl/issues/436)):
  calling a flow built with `method=:gpu` on a host array (`Vector`, `Matrix`…) now throws
  a `PreconditionError` before the integration. An AD-free GPU flow used to run on host
  arrays; an AD one failed with a raw `MethodError`. Pass device arrays (a 1-D scalar state
  is accepted), or build the flow without `method=:gpu`. (`ad_backend=AutoMooncake()` on host arrays
  is supported since [#448](https://github.com/control-toolbox/CTFlows.jl/issues/448); only
  a non-IEEE value, e.g. a `Dual`, is refused with a `PreconditionError`.)
- **Time grid of a trajectory with `saveat` and `dense=false`** ([#434](https://github.com/control-toolbox/CTFlows.jl/issues/434)):
  it is now the `saveat` grid only; it used to be the union of the `saveat` times and of
  every solver step (the trajectory options forced `save_everystep=true`). Pass
  `save_everystep=true` explicitly to get the union back. With the default (dense)
  output, `saveat` used to crash on a trajectory call; it now returns the `saveat` grid.
- **Memory with `saveat`:** a dense trajectory with `saveat` keeps the full dense
  interpolant (that is what makes it accurate between the grid points). To store only
  the grid values, pass `dense=false` as well.
- **Merged multi-phase result type:** `Integrators.merge` of SciML segments returns a
  `CTSolvers.Integrators.PiecewiseIntegrationResult` (CTSolvers ≥ 0.6) instead of a
  single flattened `SciMLIntegrationResult`. Code using only the `Integrators` accessors
  (`times`, `evaluate_at`, `final_state`, `status`, `successful`) is unaffected; code
  reading the internal `ode_sol` of a merged result is not.
- **Trajectory configs gain a `grid` field/type parameter**
  (`StateTrajectoryConfig{TS,X0,G}`, `HamiltonianTrajectoryConfig{TS,X0,P0,G}`). The
  public constructors `StateTrajectoryConfig(tspan, x0)` / `HamiltonianTrajectoryConfig(tspan, x0, p0)`
  are unchanged; only the explicit-parameter inner constructors changed.

## 0.18.1

Stable release of the 0.18 line. **No breaking change since 0.18.0-beta.** Users
upgrading from the previous stable release (0.17.2) should read the 0.18.0-beta note
below: everything is additive except the internal `TrajectoryPlots` relocation.

## Non-breaking note (0.18.0-beta)

- **Makie plotting backend for trajectories** ([#414](https://github.com/control-toolbox/CTFlows.jl/issues/414)):
  a new `CTFlowsMakie` weak-dependency extension adds `Makie.plot` / `Makie.plot!` for
  the trajectory types. All additive — no public signature, type or name changed; the
  `Plots.plot(traj)` path is unchanged (frozen by `test_plots_extension.jl`).
- **`TrajectoryPlots` case layer moved from the `CTFlowsPlots` extension into a `src`
  submodule**, `CTFlows.TrajectoryPlots` (mirror of `CTModels.PlotCase`). Only code
  reaching those *internal* helpers through
  `Base.get_extension(CTFlows, :CTFlowsPlots).TrajectoryPlots` is affected; use
  `CTFlows.TrajectoryPlots` instead. `ext/CTFlowsPlots/` (folder) is replaced by
  `ext/CTFlowsPlots.jl`.

  ```julia
  # Before
  const TP = Base.get_extension(CTFlows, :CTFlowsPlots).TrajectoryPlots

  # After
  using CTFlows: TrajectoryPlots
  ```

### Compatibility

- Needs **`CTBase` ≥ 0.30.1-beta** (`Plotting.MakieBackend` at parity with the Plots
  backend) and **`CTModels` ≥ 0.19.1-beta**. `[compat]` moves to `CTBase = "0.30"` /
  `CTModels = "0.19"`; `Makie = "0.24"` is a new weak dependency. Requires
  `CTLie` ≥ 0.2.1-beta and `CTSolvers` ≥ 0.5.6-beta (their compat betas accepting the
  same CTBase / CTModels).

## 0.17.0

### `OpenLoop` laws now require time in the control function

`CTBase.Data.OpenLoop` is now unconditionally non-autonomous. Control functions
must accept `t` as their first argument.

```julia
# Before
law = CTBase.Data.OpenLoop(() -> 1.0)

# After
law = CTBase.Data.OpenLoop(t -> 1.0)
```

This follows the CTBase control-law contract and avoids silently ignoring time.

## 0.16.0-beta

### `Flow(::VectorField)` and `Flow(::ODEFunction)` use scalar values for 1-D states

Length-one vector states are now coerced to scalars for these flow constructors,
including point and trajectory calls.

```julia
# Before
x0 = [1.0]
xf = flow(t0, x0, tf)  # a length-one vector

# After
x0 = 1.0
xf = flow(t0, x0, tf)  # a scalar
```

`Flow(::ODEProblem)` is unaffected. See the shape contract documentation.

### `Systems` gradient accessors use `get_*` names

The accessor names were changed to avoid colliding with CTBase differentiation
functions.

```julia
# Before
Systems.hamiltonian_gradient(sys)

# After
Systems.get_hamiltonian_gradient(sys)
```

The same migration applies to `variable_gradient`, `pseudo_hamiltonian_gradient`,
and `pseudo_variable_gradient`.

## 0.15.0-beta

### `Flow(vf; ad_backend=...)` is rejected for AD-free flows

The keyword is no longer silently ignored when the flow has no AD path.
Remove the keyword or use an AD-enabled flow when an AD backend is required.

```julia
# Before
flow = Flows.Flow(vf; ad_backend=backend)  # silently ignored for AD-free vf

# After
flow = Flows.Flow(vf)
```

### `CTFlows.Integrators.build_integrator` is no longer re-exported

Construct the integrator strategy through the supported `SciML` constructor.

```julia
# Before
CTFlows.Integrators.build_integrator(...)

# After
CTFlows.Integrators.SciML(; opts...)
```

## 0.14.0-beta

### `ControlledTrajectory` was renamed to `StateFlowTrajectory`

There is no compatibility alias.

```julia
# Before
isa(trajectory, Trajectories.ControlledTrajectory)

# After
isa(trajectory, Trajectories.StateFlowTrajectory)
```

### `Data` moved to `CTBase.Data`

The source implementation moved out of CTFlows. Use the CTBase namespace for
new code; `CTFlows.Data` remains only as a compatibility alias.

```julia
# Before
CTFlows.Data.VectorField(...)

# After
CTBase.Data.VectorField(...)
```

### OCP-backed point calls coerce 1-D states to scalars

Basic, controlled, and multi-phase OCP-backed point calls now follow the
1-D-is-a-scalar convention.

```julia
# Before
xf = flow(t0, [x0], tf)  # length-one vector

# After
xf = flow(t0, x0, tf)    # scalar
```

## 0.12.0-beta

### Constrained flows require a control law

A constrained control-free OCP must now be rejected explicitly. Supply a control
law when constructing a constrained flow.

```julia
# Before
Flows.Flow(ocp; constraint=g, multiplier=μ)

# After
Flows.Flow(ocp, law; constraint=g, multiplier=μ)
```

### Constrained `hamiltonian_type=:partial` is now supported

Code that relied on construction failing with `IncorrectArgument` must no longer
treat that failure as the expected behavior.

```julia
# Before
@test_throws CTBase.Exceptions.IncorrectArgument Flows.Flow(
    ocp, law; constraint=g, multiplier=μ, hamiltonian_type=:partial
)

# After
flow = Flows.Flow(
    ocp, law; constraint=g, multiplier=μ, hamiltonian_type=:partial
)
```

## 0.10.0-beta

### `Flow(ocp)` rejects OCPs with controls

`Flow(ocp)` now supports only control-free OCPs. Use the control-law constructor
for an OCP with controls.

```julia
# Before
flow = Flows.Flow(controlled_ocp)  # silently ignored the control

# After
flow = Flows.Flow(controlled_ocp, law)
```

## 0.9.4-beta

### `Common.NotProvided` moved to `CTBase.Core`

The CTFlows-local sentinel and re-export were removed.

```julia
# Before
CTFlows.Common.NotProvided

# After
CTBase.Core.NotProvided
```
