# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.20.2] - 2026-12-01

### ✨ New Features

- **The curves of a trajectory are drawn with a width of 2 by default, as in CTModels** ([CTBase#672](https://github.com/control-toolbox/CTBase.jl/issues/672)). The width is a default of the case layer, given to the `defaults` of the panels and not to their style: `plot(sol; linewidth=3)` overrides it, and `state_style=(linewidth=4,)` overrides both, with Plots and with Makie.

- **`ad_backend=` takes both forms** ([CTBase#676](https://github.com/control-toolbox/CTBase.jl/issues/676)):
  - `Flow(…; ad_backend=b)` with a ready-built strategy `b` (an `AbstractADBackend`, such as `Differentiation.DifferentiationInterface(; ad_backend=…)`) uses `b` as the backend of the flow, instead of rejecting it as an invalid option type; an ADTypes value is routed as the `:ad_backend` option of the `:di` strategy, as before. The parameter of `b` must match `method`: a `DifferentiationInterface{GPU}` without `method=:gpu`, or a CPU strategy with it, raises an `IncorrectArgument`.
  - `hamiltonian_vector_field`, `hamiltonian_gradient`, `variable_gradient`, `pseudo_hamiltonian_gradient` and `pseudo_variable_gradient` take an ADTypes value as well as a strategy; the ADTypes value is wrapped in a CPU strategy by `CTBase.Differentiation.as_ad_backend`.

### 🧪 Testing

- The Plots and Makie extension tests check the precedence of the line width: default of 2 < keyword of `plot` < `*_style`.
- `test_ad_backend_forms.jl`: `Flow(h)` and `Flow(h̃, law)` give the same flow with both forms of `ad_backend`, a GPU strategy is used with `method=:gpu`, a device mismatch is an error, an AD-free flow still rejects `ad_backend`, and the getters agree on both forms.

### 📚 Documentation

- *Optimal control flows* and *GPU flows*: `ad_backend` also takes a backend strategy, whose parameter must match `method`.

### 📦 Dependencies

- CTBase `0.30.17`, for `Differentiation.as_ad_backend` (it also brings the `defaults` of `Plotting.Panel` and the precedence rule shared by the backends of `0.30.16`).

### ✅ Compatibility

- **No breaking change**: `ad_backend=` accepts values it rejected before, and every call that worked gives the same result.

### ✅ Compatibility

- **No breaking change**: no public signature, type or name changed. The `[compat]` of `CTBase` moves to `0.30.16`, which adds the `defaults` of `Plotting.Panel`. **Visible change**: the curves of a trajectory are drawn with a width of 2 by default, instead of the default of the backend (1 with Plots, 1.5 with Makie). See [BREAKING.md](BREAKING.md).

## [0.20.1] - 2026-11-30

### 📚 Documentation

- **The `@extref` links to `pseudo_hamiltonian` resolve in the published inventories**: thirteen
  docstring links pointed to `CTFlows.Systems.pseudo_hamiltonian`, a name no inventory records,
  so a documentation that includes them, such as OptimalControl's, failed on
  `:external_cross_references`. They now link to the owner, `CTBase.Data.pseudo_hamiltonian`
  ([#552](https://github.com/control-toolbox/CTFlows.jl/issues/552)).

### ✅ Compatibility

- No change: same `[compat]` bounds as 0.20.0.

## [0.20.0] - 2026-11-26

### 💥 Breaking Changes

#### A trajectory integrated backward is returned in increasing time

- **A backward trajectory (`t0 > tf`) is returned in increasing time**, single-phase or
  multi-phase: its time grid increases from `tf` to `t0`, as for a forward call over the same
  interval ([#547](https://github.com/control-toolbox/CTFlows.jl/issues/547)). It was returned
  in integration order (a decreasing grid).
- **The objective of a backward trajectory of an OCP flow is the cost of the arc** over
  `[tf, t0]`, Mayer term `g(x(tf), x(t0))` in its order. It was computed with the bounds
  swapped: the Lagrange integral with the wrong sign, the Mayer term with swapped arguments.
- **Why**: one convention for every trajectory, whatever the direction of integration, so
  that the `Solution`, the switching structure, the duals and the plots read the same.

**Migration**:

```julia
# Before
traj = flow((1.0, 0.0), x1)
times(traj)            # [1.0, …, 0.0]

# After
traj = flow((1.0, 0.0), x1)
times(traj)            # [0.0, …, 1.0]; state(traj)(t) is unchanged
```

See [BREAKING.md](BREAKING.md).

#### The accessors of a flow have no `get_` prefix; a flow and its solution share the switching functions

- **Renamed**: `get_hamiltonian_gradient`, `get_variable_gradient`,
  `get_pseudo_hamiltonian_gradient`, `get_pseudo_variable_gradient` become
  `hamiltonian_gradient`, `variable_gradient`, `pseudo_hamiltonian_gradient`,
  `pseudo_variable_gradient` (`CTFlows.Systems`); `get_flows`, `get_jumps` become
  `phase_flows`, `jumps` (`CTFlows.MultiPhase`).
- **One function per notion**: `get_switching_times(f)` and `get_labels(f)` become
  `switching_times(f)` and `phase_labels(f)`, which are the functions
  `CTModels.Solutions.switching_times` and `phase_labels`: the same names read a flow, its
  trajectory and a `Solution`. `CTFlows.Trajectories.switching_times`, `phase_labels`,
  `left_limit` and `right_limit` are now those of `CTModels.Solutions` too, so they read the
  trajectory of a state flow when called through CTModels or OptimalControl (a `MethodError`
  before); `has_switching` reads it as well.
- **Removed**: the indexed forms `get_flow(f, i)`, `get_switching_time(f, i)`, `get_jump(f, i)`;
  index the plural ones instead.
- Every old name throws a `PreconditionError` that names its replacement.
- **Why**: the accessors of the same flow were `hamiltonian(f)` but `get_hamiltonian_gradient(f)`,
  and its switching times `get_switching_times(f)` but `switching_times(sol)` on its solution
  ([#544](https://github.com/control-toolbox/CTFlows.jl/issues/544)).

#### `Flow(ocp, law; multipliers=:label => μ)` replaces `constraint=` and `multiplier=`

- **The constraints of an arc and their multipliers are given with one keyword**,
  `multipliers`, as `constraint => multiplier` pairs: a `Pair`, a tuple or a vector of pairs, a
  `NamedTuple` or a `Dict`, the shapes `CTModels.Models.hamiltonian(ocp, u; multipliers)`
  already takes. The constraint of a pair is what `constraint=` took (a label, a function, a
  `PathConstraint`), the multiplier what `multiplier=` took.
- **`constraint=` and `multiplier=` are removed**: they raise an `IncorrectArgument` whose
  suggestion gives the rewrite.
- **Why**: the same arc was written `hamiltonian(ocp, u; multipliers=:c => μ)` for its
  Hamiltonian and `Flow(ocp, u; constraint=:c, multiplier=μ)` for its flow; with two tuples,
  a constraint and its multiplier were matched only by their position
  ([#543](https://github.com/control-toolbox/CTFlows.jl/issues/543)).

**Migration**:

```julia
# Before
Systems.get_hamiltonian_gradient(f)
MultiPhase.get_switching_times(f), MultiPhase.get_labels(f)
MultiPhase.get_flows(f), MultiPhase.get_jumps(f)
MultiPhase.get_flow(f, 1), MultiPhase.get_switching_time(f, 1), MultiPhase.get_jump(f, 1)

# After
Systems.hamiltonian_gradient(f)
MultiPhase.switching_times(f), MultiPhase.phase_labels(f)
MultiPhase.phase_flows(f), MultiPhase.jumps(f)
MultiPhase.phase_flows(f)[1], MultiPhase.switching_times(f)[1], MultiPhase.jumps(f)[1]

# Before
Flow(ocp, u; constraint=:c, multiplier=μ)
Flow(ocp, u; constraint=(:a, :b), multiplier=(μa, μb))
Flow(ocp, u; constraint=(x, u) -> x - 0.1, multiplier=(x, p) -> 2x)

# After
Flow(ocp, u; multipliers=:c => μ)
Flow(ocp, u; multipliers=(:a => μa, :b => μb))        # or (; a=μa, b=μb)
Flow(ocp, u; multipliers=((x, u) -> x - 0.1) => ((x, p) -> 2x))
```

See [BREAKING.md](BREAKING.md).

### ✨ New Features

- **A multi-phase flow integrates any horizon**
  ([#547](https://github.com/control-toolbox/CTFlows.jl/issues/547)): the horizon may start
  after the first switching time, end before the last one, lie in a single phase, or be
  backward. Only the phases met are integrated, each on its part of the horizon; a jump is
  applied at a switching time strictly inside the horizon, and inverted on a backward one (an
  additive jump is subtracted; a jump given as a function cannot be crossed backward). At a
  bound equal to a switching time, the value is the one on the side of the horizon. Point and
  trajectory calls, state and Hamiltonian flows, flows of an OCP and controlled flows.
- **`variable_costate=true` on the point call of a Hamiltonian multi-phase flow**: the costate
  of the variable is carried through the phases.
- **`Trajectories.in_increasing_time(traj)`**: a trajectory in increasing time.
- **`n_phases(f)` on a single flow** returns `1`, as `phase_flows(f)` returns a 1-tuple.

### 🐛 Bug Fixes

- **A multi-phase flow returned a wrong value, silently, when its horizon did not contain the
  switching times in order** ([#547](https://github.com/control-toolbox/CTFlows.jl/issues/547)):
  the phases were taken in the order of the concatenation, each up to its switching time,
  whatever `t0` and `tf`, so a phase could be integrated backward, or on the wrong interval.
- **The derivative with respect to a switching time was wrong** (#547): under ForwardDiff, the
  end of a phase is a `Dual`, and `0.8 >= Dual(0.8, 1.0)` is `false`, so the phase was taken
  as stopped early and the next phases were skipped — the value was right, its derivative was
  not. A shooting function differentiated with respect to a switching time now has the right
  Jacobian. The trajectory call, which threw a `MethodError` in this case, works too.

### 🧪 Testing

- **The three-arc tests of issue #440 start from the exact initial costate** `p(0) = -0.99`
  (`p` vanishes at the entry `t₁ = 0.9`), instead of `-0.982237546583301`, the costate of a
  direct solve on a coarse grid. The final costate is checked against its exact value, `0.24`,
  and the costate is checked to vanish on the boundary arc.

### 📚 Documentation

- **`flows/constrained.md`**: the same exact initial costate in the example of issue #440.

### 📦 Dependencies

- **`CTSolvers` compat `0.7.1`** (was `0.7`): `reverse` of an integration result
  ([CTSolvers#355](https://github.com/control-toolbox/CTSolvers.jl/issues/355)), which every
  trajectory call uses to return its trajectory in increasing time
  ([#547](https://github.com/control-toolbox/CTFlows.jl/issues/547)).

### ✅ Compatibility

- **Breaking**: see 💥 Breaking Changes above and [BREAKING.md](BREAKING.md).

## [0.19.1] - 2026-11-25

### 📚 Documentation

- **Every `@extref` link of the docstrings resolves in the published inventories**:
  fifteen links of the docstrings pointed to names missing from the inventories of the
  documentations, so a documentation that includes them, such as OptimalControl's, could
  not be built. `control_law`, `hamiltonian` and `pseudo_hamiltonian` now link to their
  owner, `CTBase.Data` (since 0.19.0, `CTFlows.Systems.control_law` is an alias, and the
  methods on a model are those of `CTBase.Data`, not of `CTModels.Models`); the flow calls
  link to `CTFlows.Flows._invoke_flow` (there is no `CTFlows.Flows.call`); and `merge` to
  `CTSolvers.Integrators.merge`
  ([OptimalControl#1085](https://github.com/control-toolbox/OptimalControl.jl/issues/1085)).

### ✅ Compatibility

- **Non-breaking**: documentation only; see [BREAKING.md](BREAKING.md).

## [0.19.0] - 2026-11-25

### 💥 Breaking Changes

The changes below break code written for CTFlows 0.18.3 and 0.18.4, where `label => side` and
the constrained pseudo-Hamiltonian of a flow were released: the next version is `0.19.0`
(`REL1`). ([#531](https://github.com/control-toolbox/CTFlows.jl/issues/531),
[CTModels#536](https://github.com/control-toolbox/CTModels.jl/issues/536))

#### The multiplier of a labelled constraint is the dual of the solution; `label => side` is removed

- **`Flow(ocp, law; constraint=:label, multiplier=y)`**: `y` follows the sign convention of
  the duals of a solution (ct-conventions `SGN1`–`SGN6`). On a one-sided row `y ≥ 0`; on a
  two-sided row or an equality, the sign of `y` gives the active side.
- **`label => side` is removed** from `constraint=`: the sign of the dual replaces the side.
  It raises an `IncorrectArgument` that says so.
- **Why**: one convention for the multiplier of a flow and for the dual of a solution, so a
  flow can be started from the duals of a direct solve, and its solution carries them back.

**Migration**:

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

A constraint given as a function `g ≥ 0` keeps `μ ≥ 0`. See [BREAKING.md](BREAKING.md).

#### The constrained pseudo-Hamiltonian of a flow takes the multiplier as an argument

- **`Systems.pseudo_hamiltonian(f)`** of a constrained flow is a
  `CTBase.Data.ConstrainedPseudoHamiltonian`, `H(x, p, u, μ)`, in both modes, instead of a
  pseudo-Hamiltonian `H(x, p, u)`: with the multiplier law inside in `:total` mode, and
  without the term of the constraint in `:partial` mode. `:total` composes it into a
  `CTBase.Data.ComposedConstrainedHamiltonian`, `:partial` freezes the multiplier.
- **Why**: the partial and total derivatives of the maximum principle are those of one
  function, with the multiplier explicit, as the control.

**Migration**:

```julia
# Before
H = Systems.pseudo_hamiltonian(f)
H(x, p, u)               # :total: H̃ + μ·g;  :partial: H̃ only

# After
H = Systems.pseudo_hamiltonian(f)
H(x, p, u, μ(x, p))      # H̃ + μ·g, in both modes
H(x, p, u, 0.0)          # H̃ only (the term of the constraint vanishes at μ = 0)
```

See [BREAKING.md](BREAKING.md).

#### `Systems.FrozenConstrainedPseudoHamiltonian` is removed

- **`Systems.FrozenConstrainedPseudoHamiltonian`** (exported) is removed. It is replaced by
  `CTBase.Data.freeze_multiplier`, applied to a `CTBase.Data.ConstrainedPseudoHamiltonian`: the
  multiplier is frozen, so that the gradient primitives of `CTBase.Differentiation` take the
  partial derivatives of the maximum principle.
- **Why**: the constrained pseudo-Hamiltonian, with the multiplier as an explicit argument, is
  a type of `CTBase.Data`, shared by CTModels and CTFlows.

**Migration**:

```julia
# Before
hc = Systems.FrozenConstrainedPseudoHamiltonian(h̃, g, μ_)    # H̃ + μ_·g, μ_ a value
hc(t, x, p, u, v)

# After (autonomous, fixed: use the natural arity of the traits of h̃)
H = Data.ConstrainedPseudoHamiltonian((x, p, u, μ) -> h̃(x, p, u) + sum(μ .* g(x, u)))
hc = Data.freeze_multiplier(H, μ_)
hc(t, x, p, u, v)                                           # same value, same derivatives
```

See [BREAKING.md](BREAKING.md).

### ✨ New Features

- `Flow(ocp)` and `Flow(ocp, law)` build their Hamiltonian from the CTModels getters
  (`CTModels.Models.hamiltonian`, `pseudo_hamiltonian`), and take the cost multiplier `p0`
  (abnormal case `p0 = 0`).
- State and control boxes are accepted by label in `constraint=`; the multiplier is the dual
  of the solution, and the solution carries the duals by label, also for multi-phase flows.
- `get_pseudo_hamiltonian_gradient` and `get_pseudo_variable_gradient` on a constrained flow
  return gradients taking the multiplier as an argument.
- `Systems.multiplier` is exported.

### 🛠 Enhancements

- **A `SolverFailure` from a flow call suggests `unsafe=true`**
  ([#523](https://github.com/control-toolbox/CTFlows.jl/issues/523)). The integrator that
  raises the failure does not know it is called by a flow, so its message did not mention the
  `unsafe` keyword, which returns what was computed up to the failure instead of raising. A
  point or trajectory call of a flow (`StateFlow`, `HamiltonianFlow`, `SciMLProblemFlow`)
  with `unsafe=false` now raises the failure again with the same message and return code,
  the call in its context (`point call of the flow (SciML solve)`) and, after the suggestion
  of the integrator, the suggestion to call the flow with `unsafe=true`. For a multi-phase
  flow, the context also names the phase that failed (`phase 2 of 3, …`).
- **A multiplier of the wrong dimension is rejected, by label.** In `Flow(ocp, law;
  constraint=(:a, :b), multiplier=(μa, μb))`, each multiplier is checked against the number
  of rows of its constraint when it is evaluated, and the `IncorrectArgument` names its label.
  Before, only the total number of components was checked, so a multiplier with too many
  components and another with too few could cancel out.

### 🔄 Refactoring

- `Systems.hamiltonian`, `pseudo_hamiltonian`, `control_law` and `multiplier` are the generic
  functions of `CTBase.Data` (`Systems.f === Data.f`); code that called them on a system is
  unchanged.

### 🧪 Testing

- `test/suite/flows/test_constraint_label_bounds.jl`: the dimension check of the multipliers
  by label, and a constrained flow (a path constraint and a state box, by label) with a batched `Matrix` state gives, column by column, the flow of each point, in `:total` and `:partial` modes.
- `test/suite/flows/test_solver_failure_hint.jl`: the rewrapped failure (message, return
  code, context, suggestion) for the point and trajectory calls of the single-phase, problem
  and multi-phase flows, and the calls with `unsafe=true`.

### 📚 Documentation

- Page on the cost multiplier `p0`; the constrained flow page follows the dual convention.
- API reference: the internals of `src/Flows/constraint_duals.jl` (duals of an optimal
  control flow, by label) are documented, so their `@extref` links resolve.
- ct-conventions pinned at `v0.15.0` in `AGENTS.md`.
- *Integrating*, section *Unsafe mode*: a blow-up example showing the error and the calls with
  `unsafe=true`; *Multi-phase flows*: the phase in the context of a failure.

### 📦 Dependencies

- The compat of `CTBase` moves to `0.30.15` and that of `CTModels` to `0.21.3`: the
  model-level Hamiltonian getters and the constrained pseudo-Hamiltonian type.

### ✅ Compatibility

- **Breaking**: see 💥 Breaking Changes above and [BREAKING.md](BREAKING.md); the next
  version is `0.19.0`.

## [0.18.4] - 2026-11-16

### 🐛 Bug Fixes

- **A multi-phase flow stops when a phase stops before its switching time**
  ([#526](https://github.com/control-toolbox/CTFlows.jl/issues/526)). A phase stopped early
  (`ContinuousCallback(…, terminate!)`, or a failure with `unsafe=true`) did not end the flow:
  the next phase started at the requested switching time from the state reached at the stop
  time, so the trajectory had a gap in time and the following values were wrong, with no
  error. The following phases are now not integrated and no jump is applied. A trajectory call
  returns the trajectory up to the stop time, with the switching times, the labels and the
  output grid of the phases integrated; a point call returns the state at the stop time. A
  flow whose phases all reach their switching time is unchanged.
- **A generated output grid stops at the time the solver reached**
  ([#524](https://github.com/control-toolbox/CTFlows.jl/issues/524)). When a callback
  stopped the integration early (`ContinuousCallback(…, terminate!)`), or an integration
  blew up with `unsafe=true`, the default grid and any generated grid (`grid=n`,
  `UniformGrid`, `AdaptiveGrid`) still ran to the requested final time: `time_grid(sol)[end]`
  was `tf` and the trajectory was sampled beyond the event. The grid now ends at the last
  integrated time, in forward and backward integration; in a multi-phase flow, the switching
  times before the stop are kept. A trajectory reduced to a single time is returned as it
  is. A call that reaches its final time is unchanged.

### 🧪 Testing

- Early stop of a phase of a multi-phase flow, in the trajectory and point calls: forward and
  backward, in the first, a middle and the last phase, with and without jump, plain state and
  Hamiltonian flows and `Flow(ocp, law)` flows, with ForwardDiff and with the variable check.
- Early termination is tested for the plain, Hamiltonian and `Flow(ocp, law)` flows, forward
  and backward, multi-phase, with explicit generated grids and under ForwardDiff;
  `Trajectories._effective_bounds` is tested directly.

### 📚 Documentation

- The page on multi-phase flows describes a phase that stops before its switching time.
- The page on integrating flows states that the generated grid ends at the time the solver reached.
- Documentation previews now deploy only when requested with the
  `documentation push preview` label ([#516](https://github.com/control-toolbox/CTFlows.jl/issues/516)).
- ct-conventions pinned at `v0.13.0` and ct-agents at `v0.5.0` in `AGENTS.md`; the `Release` workflow of CTActions is called from `.github/workflows/Release.yml`.
- ct-conventions pinned at `v0.14.0` in `AGENTS.md`; the header of `docs/make.jl` and `docs/README.md` give the docs build command `julia --project=docs docs/make.jl`, the command of CI, instead of `--project=.`, which let the root environment shadow `docs/` (`SITE18`, [ct-conventions#63](https://github.com/control-toolbox/ct-conventions/issues/63)).

### ✅ Compatibility

- **No breaking changes**: a bug fix of the output grid of an early-terminated integration, documentation and CI. See [BREAKING.md](BREAKING.md).

## [0.18.3] - 2026-10-24

### ✨ New Features

- **Constraint duals of a flow solution**
  ([#472](https://github.com/control-toolbox/CTFlows.jl/issues/472)). The trajectory call
  of `Flow(ocp, law; constraint=:label, multiplier=μ)` returns a `CTModels.Solution` that
  carries the duals of the path constraints of the model, rebuilt from `μ`:
  `dual(sol, ocp, :label)` works as for a direct solve, with the same convention
  ([CTSolvers.jl#288](https://github.com/control-toolbox/CTSolvers.jl/issues/288)): `μ ≥ 0`
  for a constraint with a single bound, however it is written; `−μ` / `+μ` on the lower /
  upper side of an equality or a two-sided constraint; `0` on the rows and arcs where a
  constraint is not adjoined to the flow. Multi-phase flows select the duals by phase, like
  the control, and store their left and right limits at the switching times, so the plots
  draw the jump of a multiplier at a junction.
- A constraint given as a function has no label, so its dual cannot be placed: the solution
  then carries no dual, and the flow warns once when it is built if the problem has path
  constraints, with their labels.
- The solution of a flow explains its missing duals in `infos(sol)[:missing_duals]`, which
  `dual` uses as the suggestion of its `PreconditionError` (CTModels): a constraint without
  label, or the boundary and box duals, which a flow does not compute
  ([#495](https://github.com/control-toolbox/CTFlows.jl/issues/495)).

### 📚 Documentation

- *Constrained flows*: new section *Constraint duals of a flow*: the convention (the
  pseudo-Hamiltonian is always maximised, `p⁰ = −1` for `:min`, `+1` for `:max`, so
  `min f` and `max −f` have the same costate and multipliers), the dual of each kind of
  constraint, a closed form, a three-arc example with the plotted jump of the dual, and
  what is not available (no label, boundary and box duals).

### 📦 Dependencies

- CTModels `0.21`: the limits of the path duals in the switching model (`path_dual`) and
  the sign of the box duals (control-toolbox/CTModels.jl).
- CTSolvers `0.7`: the multipliers of the NLP solvers follow one convention.

### ✅ Compatibility

- **No breaking changes**: additive. See [BREAKING.md](BREAKING.md) for the near-breaking
  notes (a new field in `OptimalControlFlow`; flow solutions now carry duals).
- `[compat]`: `CTModels = "0.21"` and `CTSolvers = "0.7"` (they were `0.20` and `0.6`); the
  suite passes against CTModels 0.21.0 and CTSolvers 0.7.0.

## [0.18.2] - 2026-10-21

### ✨ New Features

- **Switching structure of multi-phase flows**
  ([#443](https://github.com/control-toolbox/CTFlows.jl/issues/443)).
  - **Phase labels.** `Flow(...; label="bang")` names the phase a flow integrates, on
    every `Flow` constructor, the SciML ones included (`Flows.label`,
    `Flows.with_label`). `label` is routed as an action option, like `hamiltonian_type`:
    it is never passed to the strategies. Concatenation keeps the labels in order
    (`MultiPhase.get_labels`); the display of a flow shows its label, the display of a
    multi-phase flow lists them, and the display of a trajectory shows its switching
    times and its sequence of phases (`bang → · → singular`, `·` for an unlabelled
    phase; nothing when no phase is labelled).
  - **Left and right limits.** A multi-phase trajectory stays left-continuous at a
    switching time; `Trajectories.switching_times`, `Trajectories.phase_labels`,
    `Trajectories.left_limit(sol, component, i)` and `Trajectories.right_limit(sol,
    component, i)` give the switching structure of the state, costate and control.
  - **`CTModels.Solution`.** The solution of a multi-phase `Flow(ocp, law)` keeps its
    switching times, phase labels and the left and right limits of the state, costate and
    control (a `CTModels.SwitchingModel`); a labelled single-phase flow keeps its label.
  - **Plots** (Plots and Makie). A jump of the state, costate or control is drawn as a
    vertical segment; vertical lines mark the switching times (`switching_style`); the
    phase labels are written on the control panel (`phase_labels = :control | :all |
    :none`, `phase_labels_style`; an unlabelled phase gets no text); `jumps = :none`
    breaks the curve between the two limits instead of drawing the segment. The plot data comes
    from the building blocks of `CTBase.Plotting` (`splice_jumps`, `switching_vlines`,
    `phase_annotations`), shared with the plots of `CTModels.Solution`.
- **`ad_backend=AutoMooncake()` on host arrays**
  ([#448](https://github.com/control-toolbox/CTFlows.jl/issues/448)). Every AD-backed
  flow (Hamiltonian, `variable_costate`, pseudo-Hamiltonian, constrained, `Flow(ocp)`,
  `Flow(ocp, law)`, matrix batches) now integrates host arrays with Mooncake, with the
  values of `AutoForwardDiff`; the `PreconditionError` that refused host arrays is gone. The
  views of the Hamiltonian splitters reach Mooncake as dense copies through the
  `CTBaseMooncake` extension of CTBase. It pays off for large states (a full flow call at
  n = 1000: 16 ms against 231 ms with ForwardDiff; crossover near n = 100), so
  `AutoForwardDiff()` stays the CPU default. A Mooncake flow cannot be differentiated by an
  outer ForwardDiff: a `Dual` (or any non-IEEE) state, costate, time or variable now raises
  a `PreconditionError` at the call instead of Mooncake's raw error. The measurements are in
  `probe/mooncake_cpu/`.
- **Default output grid** ([#446](https://github.com/control-toolbox/CTFlows.jl/issues/446)):
  a top-level trajectory call that sets no output grid returns an `AdaptiveGrid(250)` when
  the integration is dense and the solver returns fewer than 250 times (it used to return
  the few accepted solver steps — 5 points on the energy double integrator — so
  `plot(sol)` drew a coarse polyline). 250 is the `grid_size` of the solutions of the
  direct methods: a `Solution` built by a flow becomes interchangeable with a direct one.
  The integration is unchanged (the grid is read from the dense interpolant). `grid=nothing`
  keeps the solver steps; not applied with `saveat`, a grid of times, `grid=`,
  `dense=false`, point calls, `SciMLProblemFlow` and the internal calls (decorator inner
  flow, multi-phase phases). New `Configs.AutomaticGrid` and `Flows.__grid()`. A complex-valued
  state no longer breaks the generated grids (real and imaginary parts are used).
  **Breaking-ish**, see `BREAKING.md`.
- **Output grid at the call:** a trajectory call accepts a grid instead of the time
  span — `f(range(0, 1, 101), x0, p0)`, `f([t0, t1, …, tf], x0)` or a tuple of at least
  three times — and returns the trajectory on exactly these times. The 2-tuple
  `(t0, tf)` keeps its meaning (automatic grid).
  Available on every flow (state, Hamiltonian, `Flow(ocp, law)`, multi-phase, SciML
  problem flows); on a multi-phase flow the given times are returned exactly. See
  `Configs.TimeSpec`. Combining two output grids (`saveat` with a grid at the call, or a
  grid of times with `grid=`) throws an `IncorrectArgument`.
- **Generated output grids** ([#435](https://github.com/control-toolbox/CTFlows.jl/issues/435)):
  `f((t0, tf), x0, p0; grid=spec)` returns the trajectory on exactly `n` distinct times
  generated from the span — `grid=n` / `Configs.UniformGrid(n)` (uniform) or
  `Configs.AdaptiveGrid(n; uniform=0.1)`, denser where the plotted curves (state,
  costate, control) bend (equidistribution of `‖y''‖^{1/2}`, which minimizes the error of
  the drawn polyline; about 35× better than uniform on a sharp control in our tests). On
  every flow kind, multi-phase included (switching times counted once). The integration
  is unchanged; the grid is read from the dense interpolant (`Integrators.regrid`,
  CTSolvers ≥ 0.6.0).
- **Warning on a non-dense objective:** rebuilding an OCP objective from a trajectory
  integrated with `dense=false` warns (once) that it is only accurate to the grid spacing.

### 🐛 Bug Fixes

- **Control at a switching time** ([#443](https://github.com/control-toolbox/CTFlows.jl/issues/443)):
  at an exact switching time `tᵢ`, the control of a multi-phase flow was computed with the
  law of the *next* phase at the state and costate *before* the jump, mixing the two
  sides. It is now the law of the phase that ends at `tᵢ` (left limit), consistent with
  the left-continuous state and costate; the right limit is given by `right_limit`.
- **`variable_costate=true` on a trajectory call raises a clear error**
  ([#437](https://github.com/control-toolbox/CTFlows.jl/issues/437)).
  `F((t0, tf), x0, p0; variable_costate=true)` on an `OptimalControlFlow` threw a raw
  `MethodError` (with the full `OptimalControlFlow{…}` type); it now throws a
  `PreconditionError` pointing to the point-evaluation call
  `F(t0, x0, p0, tf; variable_costate=true)`. On a Hamiltonian flow without variable
  costate capability, the trajectory call is also rejected with this message instead of
  the misleading "unsupported capability trait" one.
- **Structured errors instead of obscure `MethodError`s at call time**
  ([#436](https://github.com/control-toolbox/CTFlows.jl/issues/436)). A flow call now checks,
  before the integration: (1) the package of the AD backend is loaded — otherwise an
  `ExtensionError` names it (`Missing Mooncake`, `Hint: using Mooncake`; same for the default
  `AutoForwardDiff()` without `using ForwardDiff`), through
  `CTBase.Differentiation.check_backend` (CTBase ≥ 0.30.8); (2) a flow built with
  `method=:gpu` is called on device arrays, not host arrays — otherwise a `PreconditionError`
  (numbers, i.e. 1-D states, are accepted). (`AutoMooncake` on host arrays was refused here
  too; it is supported since [#448](https://github.com/control-toolbox/CTFlows.jl/issues/448).)
  The GPU page of the documentation states these prerequisites. **Near-breaking** for (2),
  see `BREAKING.md`.
- **`saveat` on a trajectory call no longer crashes, and keeps the solver accuracy**
  ([#434](https://github.com/control-toolbox/CTFlows.jl/issues/434)). `Flow(ocp, law;
  saveat=…)` segfaulted (Lagrange cost) or threw `UndefRefError` (Mayer cost) on
  `f((t0, tf), x0, p0)` unless `dense=false` was added: the integrator requested
  `dense=true` explicitly together with `saveat`, which SciML does not support. `saveat`
  is now an *output grid* only (CTSolvers ≥ 0.6): the integration and its dense
  interpolant are unchanged, the trajectory is returned on the `saveat` times, and the
  state, costate, control and objective stay accurate to the solver tolerances between
  them. `dense=false` is no longer required; it remains available to save memory.
- **Multi-phase trajectories keep each phase's dense interpolant.** The merged trajectory
  of a concatenated flow (`f * (t, g)`) used to be linear between the saved points (error
  ~1e-5 with tolerances 1e-12, and on the objective); it is now as accurate as a
  single-phase flow. The value at a switching time is unchanged (end of the phase that
  finishes there, before the jump).

### 🧪 Testing

- Precision regression matrix (`test/suite/integration/test_saveat_precision.jl`): every
  flow kind × {span, `saveat`, `saveat` step, call grid, call grid over `saveat`,
  `dense=false`}, against exact solutions at 1e-8 between grid points, including the
  issue's reproducer; multi-phase tolerances tightened from 1e-3 to 1e-8;
  switch-time convention characterized (`test_switch_time_convention.jl`).
- Release workflows: `ReleaseGate.yml` (the gate of a release PR, `REL1`–`REL7`) and
  `ReleaseTag.yml` (tag and GitHub release of a merged release PR) call CTActions;
  `Breakage.yml` moves to `breakage-suite.yml` (one report, the `REL1` check of a release
  PR) and also runs on push to `main`; `Documentation.yml` accepts `workflow_dispatch`.

### 📚 Documentation

- ct-conventions pinned at 0.5.0 in `AGENTS.md` (read from a git-ignored clone in
  `.conventions/`); `AGENTS.md` cites rules by identifier, `CLAUDE.md` redirects to it, and
  the references to the former Handbook become rule identifiers. One `.markdownlint.json`
  (`GEN2`) replaces the `markdownlint-disable MD024` comment of this changelog (`CHG2`).
- ct-conventions pinned at `v0.7.0` in `AGENTS.md`: the release rules `REL1`–`REL7` in the
  index, and a *Recurring tasks* section pointing to the release recipe of ct-agents.
- ct-agents pinned at `v0.2.0` and ct-conventions at `v0.7.1` in `AGENTS.md`: the recipes (the
  release) are read from a git-ignored clone in `.ct-agents/` at that tag, not from `main`
  of ct-agents, and the proposal of a release states the versions applied. The clone of the
  conventions is now `.ct-conventions/` (it was `.conventions/`), like `.ct-agents/`.
- ct-agents pinned at `v0.3.0` in `AGENTS.md`: at the close of a release the agent runs
  `release.jl audit`, which checks the trail the release left.

### 📦 Dependencies

- `CTBase` compat raised to `0.30.13` (the `CTBaseMooncake` extension).

### ✅ Compatibility

- **No breaking changes** by the `REL1` rule (no public API removed or renamed). Several
  behaviours change visibly — the default output grid of a trajectory call, the control
  at a switching time, the `label` field of `Flow`, `method=:gpu` refusing host arrays —
  and are listed in [BREAKING.md](BREAKING.md) as near-breaking. Requires `CTBase` 0.30.13,
  `CTModels` 0.20, `CTSolvers` 0.6 and `CTLie` 0.3.

## [0.18.1] - 2026-10-05

Stable release of the 0.18 line: it ships the Makie plotting backend and the
`CTFlows.TrajectoryPlots` case layer introduced in
[0.18.0-beta](#0180-beta---2026-08-29). No source change since 0.18.0-beta.

### 📚 Documentation

- **Plotting setup centralised in `docs/make.jl`, SVG output preferred** for the
  executed Plots / CairoMakie examples (#429).
- **Ordered lists converted to bullets** across `src/` docstrings and `docs/src/`
  (#427).

### 🧪 Tests

- **`FakeGPUArray` test stand-ins forward `Base.dataids` to their backing `Array`**
  (#432). GPUArrays 11.5.16 (JuliaGPU/GPUArrays.jl#784) routes `Base.dataids` for any
  `AbstractGPUArray` through `GPUArrays.storage`, which the CPU-backed fakes do not
  implement; the broadcast alias check in `_aug_assign!` then errored. Test-only — real
  GPU arrays implement `storage`.

### 🔧 CI

- **GPU probe runs on an on-demand Occidata GPU node** (#430); the throwaway `/tmp`
  wipe probe was removed (#419).

### 🧹 Maintenance

- JuliaFormatter pass on `.jl` files (#420).

### ✅ Compatibility

- **No breaking changes** since 0.18.0-beta. Relative to the previous stable release
  (0.17.2), see the 0.18.0-beta notes in [BREAKING.md](BREAKING.md) — additive, plus
  one internal relocation (`CTFlows.TrajectoryPlots`). Requires the stable `CTBase`
  0.30, `CTModels` 0.19, `CTSolvers` 0.5 and `CTLie` 0.2 releases.

## [0.18.0-beta] - 2026-08-29

### ✨ New Features

- **Makie plotting backend for trajectories** (#414). A new `CTFlowsMakie`
  weak-dependency extension (trigger: `Makie`) provides `Makie.plot` / `Makie.plot!`
  for `VectorFieldTrajectory`, `HamiltonianVectorFieldTrajectory` and
  `StateFlowTrajectory`, returning a `Makie.Figure`. Load a Makie backend package
  (`CairoMakie`, `GLMakie`, …) and `plot(traj)` renders through Makie. The backend is
  chosen by which package is loaded — `Plots.plot` → Plots, `Makie.plot` → Makie —
  with identical `description` and keyword arguments. Follows CTModels#408; needs
  `CTBase` ≥ 0.30.1-beta (`Plotting.MakieBackend` at parity) and `CTModels` ≥
  0.19.1-beta.

### 🔄 Refactoring

- **Trajectory plotting case layer moved out of the `CTFlowsPlots` extension into a
  `src` submodule, `CTFlows.TrajectoryPlots`** (mirror of `CTModels.PlotCase`). It is
  backend-free (vocabulary, panels, layout assembly) with a single entry point
  `build_figure`; the `CTFlowsPlots` / `CTFlowsMakie` extensions are now thin flat
  files that call it and hand the figure to a `CTBase.Plotting` backend. `ext/CTFlowsPlots/`
  (folder) is replaced by `ext/CTFlowsPlots.jl`. The public `Plots.plot(traj)` /
  `plot!` API — signatures, keywords, defaults and behaviour — is unchanged (frozen by
  `test_plots_extension.jl`).

### 🧪 Tests

- **`test/suite/extensions/test_makie_extension.jl`** — end-to-end matrix for the
  Makie extension (the three trajectory types, description / layout / style / overlay
  combinations, empty-canvas, error paths), mirroring `test_plots_extension.jl`.
  `CairoMakie` added to the test dependencies.
- **GPU test-runner detection recognises both `kkt` and `occidata`** (#412). The GPU flow /
  ensemble guards and the environment-contract check keyed on `RUNNER_NAME == "kkt"`; they
  now use `Main.TestCapabilities.ON_GPU_RUNNER`, which matches the `kkt` / `occidata`
  substring of `RUNNER_NAME` (the self-hosted runners register as `kkt-runner` /
  `occidata-runner`), so a broken/absent CUDA device fails loudly on either self-hosted GPU
  runner instead of being silently skipped. CPU/developer runners keep the visible
  `Test.@test_skip`.
- **Local `_cuda_on()` helpers removed** in favour of the single
  `Main.TestCapabilities.CUDA_FUNCTIONAL` device predicate. The environment-contract
  meta-test now also fails if a bare `if is_cuda_on()` / `if _cuda_on()` /
  `if CUDA.functional()` guard reappears anywhere in `test/suite/`.

### 📚 Documentation

- **`flows/trajectories.md` — "Plotting"** rewritten around the case-layer / backend
  split, with executed CairoMakie `@example`s alongside the Plots ones. New
  `TrajectoryPlots` API page and `Makie` extension API page; `docs/make.jl` loads
  `CairoMakie` and picks up `CTFlowsMakie`.

### 🔧 CI

- **`.github/workflows/` GPU jobs run on `occidata` only** (the `kkt` jobs were removed from
  `CI.yml` / `CronIntegration.yml`, and `GPUProbe.yml` targets `occidata`); workflow
  comments translated to English.

### 📦 Dependencies

- **`[compat]` `CTBase` `0.29` → `0.30`, `CTModels` `0.18` → `0.19`** (`Project.toml`
  and `docs/Project.toml`), for the Makie parity backend. `Makie` `0.24` added as a
  weak dependency; `CairoMakie` `0.15` added as a test/docs dependency. Requires
  `CTLie` ≥ 0.2.1-beta and `CTSolvers` ≥ 0.5.6-beta (compat betas accepting the same
  CTBase / CTModels).

### ✅ Compatibility

- **No breaking changes** to the public API: `Plots.plot(traj)` is unchanged and the
  new `Makie.plot(traj)` is additive. One internal relocation —
  `Base.get_extension(CTFlows, :CTFlowsPlots).TrajectoryPlots` → `CTFlows.TrajectoryPlots`.
  See [BREAKING.md](BREAKING.md).

## [0.17.2] - 2026-08-24

### 📦 Dependencies

- **CTModels compat raised to `0.18`** (from `0.16`), in `Project.toml` and
  `docs/Project.toml`. CTModels 0.18.0 changes `Components.times(sol)` to alias
  `Components.time_grid(sol)`; CTFlows never calls that generic on a `Solution` (only
  its own `Integrators.times`), so no source changes were needed.

### ✅ Compatibility

- **No breaking changes**: compat-only update, no CTFlows API affected. See
  [BREAKING.md](BREAKING.md).

## [0.17.1] - 2026-08-16

### 🐛 Bug Fixes

- **`augment=` on `OptimalControlFlow` now guarded**: the pre-v2.1.0-beta `augment=true`
  keyword (renamed to `variable_costate=true`) now raises a `PreconditionError` pointing
  to the replacement, instead of a bare `MethodError` (#402).
- **Corrected misleading suggestion in `Flow(ocp, u, g, μ)` positional-argument guard**:
  the `PreconditionError` now points to the actual supported form,
  `Flow(ocp, u; constraint=g, multiplier=μ)`, instead of the control-free `Flow(ocp; kwargs…)`
  form (#401).

## [0.17.0] - 2026-08-02

### 💥 Breaking Changes

#### `OpenLoop` laws now require a time argument

- **`CTBase.Data.OpenLoop` is now unconditionally non-autonomous**: its control
  function must accept `t` as its first argument. This follows the CTBase control-law
  contract and prevents time from being silently ignored.

**Migration**:

```julia
# Before
law = CTBase.Data.OpenLoop(() -> 1.0)

# After
law = CTBase.Data.OpenLoop(t -> 1.0)
```

See [BREAKING.md](BREAKING.md).

### ✨ New Features

- **GPU-aware flow construction**: `method=:gpu` selects GPU strategies across the
  supported `:di` and `:sciml` constructor families, with GPU-safe augmented and OCP
  flow paths and compatibility documentation.
- **Constrained pseudo-Hamiltonian flows**: support for `:total` and `:partial` modes,
  multiple path constraints, and multi-phase reconstruction for OCP and controlled flows.
- **Pseudo-Hamiltonian vector-field flows**: `Flow(h̃vf, law)` and the corresponding
  system, RHS functors, tests, and compatibility reference page.
- **Control-free OCP flows**: state-only `Flow(ocp)` calls, state-flow trajectories,
  variable-costate and multi-phase support.

### 🐛 Bug Fixes

- Corrected OCP-derived buffers and output reconstruction for batched matrices and
  immutable `SVector` states.
- Corrected flow-built solution status and success reporting by delegating to the
  underlying integration result.
- Added explicit environment contracts and GPU test skipping so unsupported GPU suites
  are reported as broken rather than silently passing.
- `Flow(ocp)` now dispatches on control dependence instead of silently ignoring controls.

### 🛠 Enhancements

- Added compatibility probes and reference pages covering flow constructors, state shapes,
  GPU execution, and pseudo-Hamiltonian vector fields.
- Improved arity diagnostics for control laws, constraints, and multipliers.
- Added function-based and component-wise jumps for multi-phase flows and cached trajectory
  projections.

### 📦 Dependencies

- Updated CTBase, CTModels, and CTSolvers compatibility ranges for the new flow and
  documentation features.

### ✅ Compatibility

- **Breaking changes**: `OpenLoop` now requires a time argument. See [BREAKING.md](BREAKING.md).
- The release also consolidates the breaking changes introduced throughout the 0.9–0.16
  beta series in [BREAKING.md](BREAKING.md).


## [0.16.3-beta] - 2026-07-29

### Fixed

- **GPU test suites now skip explicitly instead of silently** ([#375]): the GPU
  `test_gpu_flows.jl` and `test_gpu_ensemble.jl` suites used a local `is_cuda_on()`
  early-return that produced `Pass 0` on CPU — indistinguishable from having run and
  passed. Consolidated `is_cuda_on()` into a `Main.TestCapabilities` module (pattern
  from [CTSolvers.jl#190]), replaced the silent return with `Test.@test_skip false`
  (shows as `Broken`), and added an `on_gpu_runner()` guard that fails loudly if the
  `kkt` runner lost its device.

### Added

- **`test/suite/environment/test_environment_contract.jl`** ([#375]): environment
  contract tests verifying that (1) the SciML extensions are armed, (2) the GPU driver
  is functional when running on the `kkt` runner, and (3) the local `is_cuda_on()`
  anti-pattern has not been reintroduced anywhere under `test/suite/`.

### Testing

- Full suite green: **3033 pass, 2 broken** (the 2 `Broken` are the GPU testsets
  correctly marked as skipped on CPU).

## [0.16.2-beta] - 2026-07-29

### Fixed

- **`Configs.dynamics_trait` now extends `CTBase.Traits.dynamics_trait` instead of
  shadowing it** ([#369]): `Configs.dynamics_trait` was a separate generic, homonymous
  with but disjoint from `CTBase.Traits.dynamics_trait`, even though CTBase's own
  docstring documents that `Configs` contributes methods to it (like `Systems` and
  `Flows` already do). Folded in as a `Traits.dynamics_trait` method; the redundant
  `Configs` export was dropped. Non-breaking for callers: every existing call site
  keeps working via the `CTBase.Traits` generic.

### Changed

- **BREAKING — `Systems` gradient accessors renamed to `get_*`** ([#368]):
  `Systems.{hamiltonian,variable,pseudo_hamiltonian,pseudo_variable}_gradient` shared
  their name with the unrelated `CTBase.Differentiation` compute functions of the same
  name, forcing readers to track qualification at every call site to tell accessor from
  compute function apart. Renamed to
  `get_{hamiltonian,variable,pseudo_hamiltonian,pseudo_variable}_gradient`, matching
  the `get_*` accessor convention already used by `CTFlows.MultiPhase`.

## [0.16.1-beta] - 2026-07-28

### Changed

- **`Trajectories.{state,control,costate,objective,time_grid}` are now methods of the
  `CTModels.Components` generics of the same name** ([#370]), instead of distinct
  CTFlows-local generics that happened to share a spelling. `VectorFieldTrajectory`,
  `HamiltonianVectorFieldTrajectory` and `StateFlowTrajectory` contribute methods to
  `CTModels.Components.{state,control,costate,objective,time_grid}` rather than shadowing
  them. Non-breaking for callers: every existing call site and export keeps working
  unchanged; the only observable difference is that `parentmodule` changes and that
  importing both `CTFlows.Trajectories` and `CTModels.Components` accessors into one
  module now succeeds instead of erroring.

## [0.16.0-beta] - 2026-07-25

### Fixed

- **`Flow(ocp)`/`Flow(ocp, law)` now support batched (`Matrix`) states and `SVector`
  states** ([#358]): the OCP-derived derivative buffer was sized from the OCP's
  *declared* dimension rather than the runtime shape of the state actually passed in,
  breaking every batched `Matrix` state; and on the non-AD paths (`Flow(ocp)`'s
  state-only call, `Flow(ocp, OpenLoop/ClosedLoop)`), `_finalize_vf` returned a plain
  `Vector` instead of reconstructing the state's own container type, breaking
  OrdinaryDiffEq's out-of-place type-constancy on `SVector` states. Fixed by a new,
  more specific `Systems._buffer_like(::AbstractMatrix, ...)` dispatch, a runtime
  `_apply_dim_coerce` guard so a declared-dimension-1 coercion never collapses a
  batched `Matrix`, and a container-preserving `_finalize_vf`.

### Changed

- **BREAKING — "1-D = scalar" convention extended to `Flow(::VectorField)` and
  `Flow(::ODEFunction)`** ([#357]): these two constructors previously preserved a
  length-1 `Vector`/`SVector` state as-is; they now collapse it to a scalar end-to-end
  (point and trajectory calls), matching the existing Hamiltonian/OCP behaviour.
  `Flow(::ODEProblem)` is unaffected — it bypasses CTFlows' own `Systems`/`Trajectories`
  dispatch via a direct `SciMLBase.remake`/`solve`, so there is nothing for the
  coercion to attach to. Fixed a related regression this surfaced in `MultiPhase`'s
  inter-phase state handoff for length-1-vector flows (mismatched
  `VectorFieldTrajectory` type parameters across phases). New reference page
  [`docs/src/compatibility/shape_contract.md`](https://control-toolbox.org/CTFlows.jl/dev/compatibility/shape_contract.html)
  documents the convention across every constructor.

### CI

- Fixed label-gated workflows (`CI`, `Documentation`, `Breakage`, `CPUProbe`/`GPUProbe`)
  re-running already-matched jobs when several gating labels were added to a PR in
  quick succession.

### Testing

- Full suite green: **2918/2918**.

## [0.15.1-beta] - 2026-07-24

### Added

- **`Flow(h̃vf, law)`** — a `HamiltonianFlow` built from a
  [`CTBase.Data.PseudoHamiltonianVectorField`](@extref CTBase.Data.PseudoHamiltonianVectorField)
  `h̃vf(t,x,p,u,v) = (ẋ,ṗ)` (a pseudo-Hamiltonian already differentiated by hand, with an
  explicit control argument) and a `DynClosedLoop` control law. The vector-field
  counterpart of `Flow(h̃, law)`: no AD, no `hamiltonian_type` option — only one mode,
  the hand-differentiated analogue of `:partial`. `OpenLoop`/`ClosedLoop` laws are
  rejected with a `PreconditionError` (a pseudo-Hamiltonian vector field needs the
  costate `p`, which those laws do not provide), same as `Flow(h̃, law)`.
  - **New `Systems.PseudoHamiltonianVectorFieldSystem`** wrapping the `h̃vf` and the
    `law`, with `Traits.ad_trait = WithoutAD`, in-place and out-of-place RHS support,
    and variable-costate (`dpv`) support — mirrors `Systems.HamiltonianVectorFieldSystem`.
    No `hamiltonian(sys)` accessor, matching that system's existing gap.
  - **New RHS functor hierarchy** `Systems.AbstractPseudoHVFRHS`/`AbstractIPPseudoHVFRHS`/`AbstractOoPPseudoHVFRHS`,
    mirroring `Systems.AbstractHVFRHS`, threading the control law's evaluation
    `u = law(t, x, p, v)` ahead of each `h̃vf` call.
  - **New compatibility page**
    [`docs/src/compatibility/pseudo_hamiltonian_vector_field.md`](https://control-toolbox.org/CTFlows.jl/dev/compatibility/pseudo_hamiltonian_vector_field.html),
    probe-backed: matches `Flow(HamiltonianVectorField)` exactly, including `Complex`
    and hand-built `ForwardDiff.Dual` states (both fail on the AD-based `Flow(h̃, law)`,
    both work here — no internal AD to collide with). Only caveat is the same
    in-place + immutable-`u0` (`SVector`/`SMatrix`) performance warning as
    `Flow(HamiltonianVectorField)`.
- Fills the missing corner of the `Data`-type grid: `Hamiltonian`/`PseudoHamiltonian`
  (AD) vs. `HamiltonianVectorField`/`PseudoHamiltonianVectorField` (no AD), crossed
  with no-control vs. control+law. Depends on
  [CTBase.jl v0.28.5-beta](https://github.com/control-toolbox/CTBase.jl/releases/tag/v0.28.5-beta),
  which adds the underlying `Data.PseudoHamiltonianVectorField` type. Tracks
  [#360](https://github.com/control-toolbox/CTFlows.jl/issues/360).

### Testing

- Added `test/suite/systems/test_pseudo_hamiltonian_vector_field_system.jl` (21 tests)
  and `test/suite/systems/test_pseudo_hvf_rhs_functors.jl` (41 tests).
- Extended `test/suite/flows/test_building_flows.jl` with the new `Flow(h̃vf, law)`
  constructor (default + keyword options, analytic-solution match, `OpenLoop`/`ClosedLoop`
  rejection).
- Full suite green: **2959/2959**.

## [0.15.0-beta] - 2026-07-23

### Added

- **GPU documentation** (GPU roadmap-v4 §5, phase 5): two new pages. *GPU flows*
  (`docs/src/flows/gpu.md`) is the user guide — when a device helps and when it does not, the
  `method=:gpu` opt-in, the scalar-indexing contract that every user-supplied closure must obey
  (dynamics **and** Mayer/Lagrange), the per-device AD defaults, and the validated `DiffEqGPU`
  ensemble pattern with its inverted right-hand-side rule. *GPU internals*
  (`docs/src/dev/gpu-internals.md`) is the design record — why the device is a strategy
  parameter, the `method=:gpu` routing path, the three coercion helpers, the AD-backend
  decision and its rejected alternatives, and how the device tests are run in CI. Every device
  snippet is traceable to a row of the GPU test suites. Also registers
  `src/Systems/coercion.jl` in the API reference, which was missing — its helpers were
  referenced from other docstrings but had no rendered page.
- **`method=:gpu` device selection on every `Flow(...)` constructor** (GPU roadmap-v4 §5,
  phase 2): registers the now-parameterized `SciML{P}` (CTSolvers `v0.4.30-beta`) and
  `DifferentiationInterface{P}` (CTBase `v0.28.1-beta`) strategies with `[CPU, GPU]`. A single
  `method=:gpu` token resolves `GPU` for both the `:di` and `:sciml` families at once. Default
  (no `method`) behaviour is byte-identical to before.

### Changed

- **Unified flow construction** onto one resolution mechanism keyed by `Traits.ad_trait`
  (`WithAD` vs `WithoutAD`), retiring direct use of the re-exported `CTSolvers.Integrators.build_integrator`
  in favour of a shared internal `_build_integrator` helper.
- **BREAKING** — `Flow(vf; ad_backend=…)` on an **AD-free** flow is now rejected as an unknown
  option instead of being silently ignored (the AD-free plan has no `:di` family).

### Removed

- **BREAKING** — `CTFlows.Integrators.build_integrator` (a re-export of
  `CTSolvers.Integrators.build_integrator`) is no longer re-exported: nothing inside CTFlows
  called it since flow construction moved to `_build_integrator` above, and no other
  `CTFlows.Integrators` symbol depended on it. Construct the integrator strategy directly —
  `CTSolvers.Integrators.SciML(; opts...)` (re-exported as `CTFlows.Integrators.SciML`) — instead.

### Fixed

- **Augmented & OCP flows are now GPU-clean** (GPU roadmap-v4 §5, phase 3): the variable-costate
  RHS `_aug_assign!` device-adapts the host `∂pv` block (`-∂H/∂v`, produced from the host-side
  `v`) to `du`'s array type before assignment — one localized fix covering all four augmented
  functors — clearing the `GPUCompiler.KernelError` on `variable_costate` flows. The OCP
  "1-D = scalar" coercion cluster (`_dim_coerce`, the `OCPControlled`/`OCPStateVectorFieldFunction`
  field bounds, `_finalize_vf`) and the `_ham_split_solution` scalar branch now route through the
  GPU-safe `Systems._safe_only` instead of raw `only`, so a length-1 device buffer no longer
  scalar-indexes. CPU behaviour is byte-identical; on-device assertions land in phase 4.

## [0.14.0-beta] - 2026-07-17

### Added

- **Basic (non-Hamiltonian) `Flow(ocp)` call without a costate** (§6, [#230]):
  `xf = f(t0, x0, tf; variable=v)` for a control-free OCP — the direct-shooting use case.
  Same `Flow(ocp)` object, dispatched on arity via a new inner `state_flow`; a trajectory
  call returns a `StateFlowTrajectory` with `law = nothing` (objective kept, no control,
  no costate). `Flow(ocp, law)` with a `DynClosedLoop` law has no such call (its dynamics
  need the costate) and raises a `PreconditionError` suggesting `f(t0, x0, p0, tf)`.
- **`Systems.vector_field` getter** (§7, [#185]): returns the vector field of a state flow.
  `Systems.hamiltonian_vector_field` extended to accept `AbstractHamiltonian`, covering
  `ComposedHamiltonian` from OCP + law.
- **Function-based jumps and per-component `nothing` for multi-phase flows**:
  `_apply_component_jump` with 3 dispatches — additive (`v .+ j`), callable (`j(v)`), and
  identity (`nothing`). Applies to both state-only and Hamiltonian multi-phase flows,
  enabling state-dependent costate jumps and partial jumps.
- **Cached trajectory projections** (§9): accessors return stored functors instead of
  rebuilding one per call.
- **Variable-costate free-time tests** (§8, [#231]): `v = t0` and `v = (t0, tf)` cases,
  plus the transversality note in the guide.
- **Dimension/shape test coverage**: 20 new tests across 8 files enforcing the "1-D =
  scalar" convention (vector `x0` → scalar output for OCP-backed flows), n-D vector
  preservation, and matrix 1×1 / 2×2 conventions for `StateFlow`, `HamiltonianFlow`, and
  `MultiPhaseStateFlow`.
- **New documentation pages**: `trajectories.md` (solution types and accessors),
  `control_laws.md` (control law types and flow paths), with executed examples and plot
  recipes.

### Changed

- **BREAKING — `ControlledTrajectory` renamed to `StateFlowTrajectory`** (no compat alias).
  The type is produced by three state flows (`Flow(fc, law)`, `Flow(ocp, law)`, and the
  new basic `Flow(ocp)`), so its invariant is "trajectory of a state flow", not "there is
  a control".
- **BREAKING — `Data` module moved to `CTBase.Data`.** `src/Data/` deleted; `CTFlows.Data`
  is now an alias via `using CTBase.Data` (re-exports `VectorField`/`Hamiltonian`/… for
  back-compat).
- **BREAKING — 1-D scalar coercion on OCP-backed flow point calls.** `OptimalControlFlow`
  basic call, `ControlledFlow` point call, and `MultiPhaseStateFlow` point call now coerce
  length-1 vector outputs to scalars via `_flow_state_coerce` / `Systems._coerce_state`,
  matching the existing Hamiltonian call behavior. Raw `StateFlow` (from `VectorField` /
  `ODEProblem`) intentionally preserves the input type.
- **Targeted helper renames**: `_controlled_state_coerce` → `_flow_state_coerce`,
  `_controlled_objective` → `_state_flow_objective`.
- **Consolidated objective core** `_flow_objective` and single feedback-dispatched
  `_control_of`, removing duplication between Hamiltonian and state paths.
- **New fields** on `StateFlowTrajectory`, `HamiltonianVectorFieldTrajectory`, and
  `OptimalControlFlow` (constructor signatures preserved).
- **New export** `Systems.vector_field`.

## [0.13.1-beta] - 2026-07-16

### Added

- **Real `status`/`successful` on flow-built `CTModels.Solution`s**: `_build_ocp_solution`
  previously hard-coded `successful=true` and left `status` unset, discarding the actual ODE
  termination info. It now delegates to `Integrators.status`/`Integrators.successful`
  (requires CTSolvers v0.4.29-beta, which added these accessors to
  `AbstractIntegrationResult`), so a degraded or forced-`unsafe=true` integration is reported
  truthfully on the resulting `CTModels.Solution` — single-phase, control-free, and merged
  multi-phase alike.
- **`status`/`successful` delegation on all trajectory wrappers**: added to
  `HamiltonianVectorFieldTrajectory`, `VectorFieldTrajectory`, and `ControlledTrajectory`
  (via its inner state trajectory), matching the existing
  `final_state`/`times`/`evaluate_at`/`merge` delegation already present on all three.

### Changed

- **`CTBase` compat bumped to `0.28`** (pulled in transitively by CTSolvers v0.4.29-beta).

## [0.13.0-beta] - 2026-07-11

### Added

- **Multiple simultaneous path constraints**: `constraint`/`multiplier` accept **tuples**
  of matched length to combine several separately-defined constraints —
  `Flow(ocp, law; constraint=(g1, g2), multiplier=(μ1, μ2))` — resolved by concatenation
  (`Σᵢ μᵢ·gᵢ`), in both `:total` and `:partial`. A single constraint carrier that is itself
  vector-valued (a `:path` label or function returning a vector, paired with a vector
  multiplier) already worked with no code changes — the tuple form is for combining
  *distinct* carriers.
- **MultiPhase reconstruction for OCP-built flows**: a multi-phase `*` concatenation of
  `OptimalControlFlow`s (built via `Flow(ocp, law)`) now evaluates — previously it errored
  with `MethodError: no method matching _evaluate_phase(::OptimalControlFlow, …)`. A
  trajectory call returns a `CTModels.Solution` with a **piecewise** control reconstructed
  from the per-phase laws and switching times, matching the return type of a single-phase
  OCP flow. Requires all phases to share the same OCP.
- **MultiPhase reconstruction for `ControlledFlow` concatenation**: the symmetric state-flow
  case — a multi-phase `*` of `ControlledFlow`s (`Flow(ocp, law)` with an `OpenLoop` /
  `ClosedLoop` law, or `Flow(fc, law)`) now returns a `ControlledTrajectory` with piecewise
  reconstructed control, previously erroring the same way.
- **Arity-checking for OCP convenience constructors**: `Flow(ocp, u::Function)` and raw
  `Function` `constraint`/`multiplier` specs wrap the user's function with the OCP's own
  time/variable dependence; when the function has a single method (arity detection is
  skipped if ambiguous — multiple dispatch or default arguments), a mismatched arity is now
  caught up front and raised as one `CTBase.Exceptions.IncorrectArgument` naming the real
  expected syntax for every mismatched control law / constraint / multiplier, instead of
  surfacing as an opaque `MethodError` deep inside AD or integration. The error also points
  to the explicit constructors (`DynClosedLoop`/`OpenLoop`/`ClosedLoop`,
  `MixedConstraint`/`StateConstraint`/`ControlConstraint`, `Multiplier`) as an escape hatch.
- **[Constrained flows](https://control-toolbox.org/CTFlows.jl/dev/flows/constrained.html)
  guide chapter**: the `constraint`/`multiplier` API, the `g ≥ 0` sign convention (vs.
  Maurer's `c ≤ 0`), multiple constraints, the `:total`/`:partial` semantics with the PMP
  symplectic-gradient decomposition explaining *why* the two modes agree on a constrained
  arc, and two worked examples (Goddard, order 1; double integrator, order 2).

## [0.12.0-beta] - 2026-07-10

### Added

- **Constrained pseudo-Hamiltonian flows (`:partial` mode)**: `Flow(ocp, law; constraint,
  multiplier, hamiltonian_type=:partial)` now integrates the constrained Hamiltonian
  `H = H̃ + μ·g` with **both** the control `u` **and** the multiplier value `μ` frozen at
  their feedback values during differentiation — `g` is differentiated in `(x, p, v)`, `μ`
  is not. This is the constrained counterpart of the unconstrained `:partial` mode and is
  sound on a boundary arc (where `g ≡ 0`, the neglected `(∂μ/∂z)ᵀg` term vanishes). See
  `.reports/constraints-and-duals/math.md`.
  - New `CTFlows.Systems.ConstrainedPseudoHamiltonianSystem` (carrying the base `H̃`, the
    law, `g` and `μ` separately) with dedicated RHS functors that evaluate `μ` before the
    gradient call and freeze it; and `FrozenConstrainedPseudoHamiltonian`, a
    frozen-multiplier `CTBase.Data.AbstractPseudoHamiltonian` used by those functors.
  - The variable-costate path picks up `ṗᵥ ∋ −μᵀ ∂g/∂v` at frozen `μ`.
  - Lifts the PR-3 guard that rejected constrained flows with `hamiltonian_type=:partial`.

### Changed

- **BREAKING — constrained flows are only defined with a control law.** `Flow(ocp;
  constraint=…, multiplier=…)` on a **control-free** OCP now throws an explicit
  `CTBase.Exceptions.PreconditionError` (previously an `IncorrectArgument` about an unknown
  option): a state constraint has no well-defined place in a control-free OCP Hamiltonian
  flow. Use `Flow(ocp, law; constraint=…, multiplier=…)`. This reverses the design note's
  earlier "control-free constrained flows stay supported" position.
- **BREAKING — constrained `Flow(ocp, law; constraint, multiplier, hamiltonian_type=:partial)`
  no longer errors.** It previously threw `IncorrectArgument` ("not yet supported"); it now
  integrates the frozen-multiplier constrained flow. Code relying on that error is affected.

## [0.11.0-beta] - 2026-07-10

### Added

- **Constrained pseudo-Hamiltonian flows (`:total` mode)**: `Flow(ocp, law; constraint, multiplier)`
  builds the flow of the constrained Hamiltonian `H = H̃ + μ·g`, where `g` is a path
  constraint and `μ` a user-supplied Lagrange multiplier.
  - `constraint` accepts a `:path` constraint **label** (`Symbol`), a
    `CTBase.Data.PathConstraint`, or a plain function with the OCP's natural arity.
  - `multiplier` accepts a `CTBase.Data.Multiplier` or a plain function `μ(x,p)` /
    `μ(t,x,p)` / `μ(x,p,v)` / `μ(t,x,p,v)`.
  - The constraint term is differentiated *through* in the `:total` mode (total derivative,
    chain-rule through the law and `μ`); a dedicated guide chapter on the `:total` vs
    `:partial` semantics is planned.
  - `constraint`/`multiplier` are paired (both-or-neither); a single one throws
    `IncorrectArgument`. Constrained flows with `hamiltonian_type=:partial` are not yet
    supported (planned for a later release) and are rejected at construction.
  - The unconstrained flow paths are untouched (dispatch selects the constrained
    pseudo-Hamiltonian only when a constraint is supplied).

### Requires

- CTBase ≥ 0.27.4-beta and CTModels ≥ 0.15.2-beta (AD-friendly constraint-by-label
  functors, needed to differentiate a labelled path constraint through the `:total` flow).

## [0.10.0-beta] - 2026-06-28

### Fixed

- **`Flow(ocp::CTModels.Models.Model)` now dispatches on control dependence.** Previously the
  constructor matched *any* model and silently built a Hamiltonian flow even for problems with a
  control input (ignoring the control — a latent correctness bug). It now re-dispatches on the
  `CTBase.Traits.ControlDependence` trait: a control-free OCP builds the flow as before, while a
  with-control OCP throws a descriptive `CTBase.Exceptions.PreconditionError` (the control-law /
  PMP path is not built here).

### Changed

- **Hardened the closed dispatch tables in `Flows/calling.jl`.** Added catch-all fallbacks for
  unforeseen `VariableDependence` and variable-costate capability trait values, so an unexpected
  tag yields a clean `PreconditionError` instead of a raw `MethodError`.

### Tests

- Added with-control and catch-all fallback tests.
- **Made the AD extension trigger explicit:** added `import ForwardDiff` to the test files that use
  an `AutoForwardDiff` backend (so `DifferentiationInterfaceForwardDiff`, which provides the fast
  pushforward path, loads when a file is run in isolation rather than relying on test-run order).

### Dependencies

- Bump CTBase compat to `0.26` (adds the `ControlDependence` trait family) and CTModels compat to
  `0.14` (implements the trait on `Model`). Requires CTLie ≥ `0.1.1` (widened CTBase compat).

## [0.9.4-beta] - 2026-06-26

### Changed

- **Breaking (internal sentinel):** `CTFlows.Common.NotProvided` / `CTFlows.Common.NotProvidedType` are removed.
  The local `struct NotProvided end` is deleted and there is **no re-export** — all code uses
  `CTBase.Core.NotProvided` (singleton instance of `CTBase.Core.NotProvidedType`) directly.
- `__variable()` default now returns `CTBase.Core.NotProvided`.
- `Flows/calling.jl` dispatch updated: `::Type{Common.NotProvided}` → `::Type{Core.NotProvidedType}`.
- DifferentialGeometry AD-backend sentinel and the SciML extensions consume `CTBase.Core.NotProvided` directly.

### Dependencies

- Bump CTBase compat to `0.25` (CTBase 0.25 moves `NotProvided`/`NotProvidedType` to `CTBase.Core`).

## [0.8.24-beta] - 2026-04-20

### Changed

- Version bump to 0.8.24-beta
- Added `<:CTModels.OCP.AbstractDefinition` parameter to `ControlFreeModel` and `WithControlModel` type aliases

## [0.8.23] - 2026-04-06

### Added

- `augment=true` keyword for `OptimalControlFlow` point evaluation
- Computes costate `pv(tf)` associated with variable `v` with initial condition `pv(t0) = 0`
- Implementation uses `Flow(Hamiltonian(H_aug))` to avoid `::ctVector` type constraints
- Returns triple `(xf, pf, pvf)` when `augment=true`, standard `(xf, pf)` when `augment=false`
- Support for scalar and vector states and variables with automatic type handling
- Comprehensive test suite with 55 tests covering all combinations and edge cases

### Changed

- Modified `OptimalControlFlow` to store Hamiltonian for augmented system construction
- Updated `__ocp_Flow` to pass Hamiltonian to constructor
- Updated `concatenate` functions to preserve Hamiltonian parameter
- Fixed scalar/vector assignment issues in `rhs_augmented` using explicit loops

### Fixed

- Resolved `ForwardDiff.Dual` type conversion errors with `::ctVector` constraint in `Dynamics`
- Fixed `copyto!` broadcast errors when variable dimension is 1 (scalar)
- Proper error handling for `augment=true` on Fixed models and trajectory calls

### Test

- Added 55 comprehensive tests in `test_augmented_flow.jl`
- Tests include unit tests for `rhs_augmented`, reference implementations, error cases, and mathematical correctness
- All tests pass with both scalar and vector variables
- Zero regression in existing functionality

## [0.8.21-beta] - 2026-04-06

### Added

- Support for control-free optimal control problems (parameter estimation, optimal design)
- New type aliases: `ControlFreeModel` and `WithControlModel` for dispatch
- New `Flow(ocp)` constructor for control-free problems without control variables
- New `Flow(ocp, g, μ)` constructor for control-free problems with state constraints and multipliers
- New `makeH` variants passing `Float64[]` as control for control-free Hamiltonians
- New `__create_hamiltonian` overloads for control-free OCPs with/without constraints
- Dummy `ControlLaw` returning `Float64[]` for compatibility with control-free problems
- Comprehensive test suite with 17 new tests covering all control-free functionality
- PreconditionError guards with clear error messages for invalid usage

### Changed

- Enhanced `Flow(ocp, u)` methods to reject control-free problems with descriptive errors
- Updated documentation with examples for control-free problem usage
- Maintained full backward compatibility with existing control-based flows

### Fixed

- Fixed type dispatch for control-free vs control-based optimal control problems
- Fixed Hamiltonian construction for problems with zero control dimension
- Fixed solution conversion to handle empty control trajectories correctly

### Test

- Added 17 comprehensive tests for control-free functionality
- Tests cover construction, integration, guards, constraints, variable parameters, and type stability
- All 45 tests now pass (28 existing + 17 new)
- Zero regression in existing functionality

## [0.8.20] - 2026-04-02

### Changed

- Bumped version from 0.8.19-beta to 0.8.20
- Added automatic Julia formatter pull requests via GitHub Actions

## [0.8.19-beta] - 2026-04-02

### Added

- Runtime consistency checks for @Lie macro to prevent silent argument ignoring
- Automatic detection of TimeDependence (TD) and VariableDependence (VD) mismatches between typed operands
- Clear error messages when user-provided autonomous/variable arguments conflict with operand types
- Support for mixed Function + VectorField/Hamiltonian combinations with proper validation

### Changed

- Modified __parse_lie_args() to track which arguments user explicitly provided
- Added _get_TD() and _get_VD() accessor functions for runtime type parameter extraction
- Created __check_bracket_consistency() function for centralized validation logic
- Updated __transform_lie_poisson_expression() to call consistency checks before bracket computation
- Enhanced @Lie macro to pass has_autonomous and has_variable flags to validation logic

### Fixed

- Fixed issue where autonomous/variable keyword arguments were silently ignored when used with already typed VectorField/Hamiltonian operands
- Fixed test syntax errors with parentheses for macro + isa expressions
- Improved error handling with clear IncorrectArgument messages instead of cryptic MethodErrors

### Test

- Added 47 comprehensive test scenarios covering all TD/VD combinations
- Tests include TD mismatches, VD mismatches, user argument conflicts, mixed types, and nested brackets
- All error cases provide clear, descriptive error messages

## [0.8.18] - 2026-04-01

### Changed

- Updated version from 0.8.17-beta to 0.8.18

## [0.8.17-beta] - 2026-03-26

### Changed

- Refactored @Lie macro for improved maintainability and testability
- Extracted helper functions: __is_mixed_usage(), __parse_lie_args(), __transform_lie_poisson_expression()
- Added comprehensive documentation with examples for all helper functions
- Added 40+ new tests covering macro functionality and error cases
- Replaced ArgumentError with CTBase.Exceptions.IncorrectArgument for better error handling
- Qualified function calls with CTFlows. to avoid namespace conflicts
- Improved code structure with separation of concerns

## [0.8.16-beta] - 2026-03-17

### Changed

- Updated version to 0.8.16-beta
- Added linear interpolation for control in OptimalControlFlowSolution

## [0.8.15] - 2026-03-08

### Changed

- Updated version from 0.8.14-beta to 0.8.15

## [0.8.14-beta] - 2025-02-13

### Changed

- Updated version to 0.8.14-beta
- Updated CTModels compatibility from 0.8 to 0.9

## [0.8.13-beta] - 2025-02-10

### Changed

- Updated version to 0.8.13-beta
- Updated docs/Project.toml version to match

## [0.8.12-beta] - 2025-02-10

### Changed

- Updated version to 0.8.12-beta
- Updated .gitignore: changed `reports/` to `.reports/`
- Updated GitHub workflows (CI.yml, Coverage.yml, Documentation.yml) to trigger on main branch and tags

## [0.8.11-beta.1] - 2025-02-10

### Changed

- Version bump to 0.8.11-beta.1

## [0.8.11-beta] - 2025-02-10

### Changed

- Widened CTModels compatibility to support versions 0.6 and 0.7

## [0.8.10-beta] - 2025-02-10

### Changed

- Updated version to 0.8.10-beta
- Added CTBase v0.17 compatibility

## [0.8.9] and earlier

### Changed

- Updated README with latest ABOUT.md, INSTALL.md, CONTRIBUTING.md and badges
- Added spell check workflow
- Updated CI configuration
- Added automatic Julia formatter pull requests
- Updated Breakage.yml to handle more pull request types
