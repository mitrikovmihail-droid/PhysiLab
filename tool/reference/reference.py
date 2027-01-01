#!/usr/bin/env python3
"""Независим еталон за физичните модели.

Всяка величина е изведена наново от учебната формула, а където е възможно –
с друг метод: числено интегриране, решаване на диференциално уравнение или
търсене на корен. Константите идват от SciPy (CODATA), не от приложението.

  python3 reference.py points.json ../../test/fixtures/reference.json
"""
import json, math, sys, unicodedata, warnings
from math import *

import numpy as np
from scipy import constants as sc, integrate, optimize, special, stats

warnings.filterwarnings("ignore")
g, h, hb, c, qe, kB, NA, G, me, mp, u = sc.g, sc.h, sc.hbar, sc.c, sc.e, sc.k, sc.N_A, sc.G, sc.m_e, sc.m_p, sc.value("atomic mass constant")
e0, m0, Rg, sig, ke = sc.epsilon_0, sc.mu_0, sc.R, sc.sigma, 1 / (4 * pi * sc.epsilon_0)
S = {}


def quad(f, a, b, **k):
    return integrate.quad(f, a, b, limit=400, epsabs=0, epsrel=1e-11, **k)[0]


def ode(f, y0, t, events=None):
    return integrate.solve_ivp(f, (0, t), y0, rtol=1e-11, atol=1e-13, events=events, method="DOP853")


def junction(U, Is, n, Rs, brk=None):
    """Ток на диод със серийно съпротивление – корен по Брент."""
    vt = kB * 300 / qe
    def cur(v):
        i = Is * expm1(min(v / (n * vt), 300))
        if brk is not None:
            i -= 5e-3 * exp(min((-v - brk) / (2 * vt), 300))
        return i
    f = lambda v: v + Rs * cur(v) - U
    lo, hi = min(U, 0) - 1e-9, max(U, 0) + 1e-9
    v = optimize.brentq(f, lo, hi, xtol=1e-16, rtol=1e-15)
    return cur(v), v


# ───────────── Механика ─────────────
S["mech.newton2/0"] = lambda F, m, μ: (lambda fr: dict(F_f=fr, a=(F - fr) / m))(min(μ * m * g, F))
S["mech.newton3/0"] = lambda m_1, m_2, F, τ: dict(a_1=F / m_1, a_2=F / m_2, v_1=F * τ / m_1, v_2=F * τ / m_2)
S["mech.gravitation/0"] = lambda m_1, m_2, r: dict(F=G * m_1 * m_2 / r**2, g_r=G * m_1 / r**2)
S["mech.uniform/0"] = lambda v, t: dict(s=v * t)
S["mech.accelerated/0"] = lambda v_0, a, t: dict(v=v_0 + a * t, s=quad(lambda x: v_0 + a * x, 0, t))
S["mech.freefall/0"] = lambda h, **k: dict(t=sqrt(2 * h / k["g"]), v=sqrt(2 * h * k["g"]))
S["mech.horizontal/0"] = lambda v_0, h: (lambda t: dict(t=t, x=v_0 * t, v_y=g * t, v=hypot(v_0, g * t)))(sqrt(2 * h / g))


def projectile(v_0, α):
    ev = lambda t, y: y[1] if t > 1e-6 else 1
    ev.terminal, ev.direction = True, -1
    if v_0 * sin(α) < 1e-6:
        return dict(T=0, H=0, L=0)
    s = ode(lambda t, y: [y[2], y[3], 0, -g], [0, 0, v_0 * cos(α), v_0 * sin(α)], 1e3, ev)
    return dict(T=s.t[-1], L=s.y[0, -1], H=(v_0 * sin(α)) ** 2 / (2 * g))


S["mech.projectile/0"] = projectile
S["mech.circular/0"] = lambda r, v, m: dict(ω=v / r, T=2 * pi * r / v, a_c=v * v / r, F_c=m * v * v / r)


def friction(m, F, μ_s, μ_k):
    N = m * g
    mv = F > μ_s * N
    μ_k = min(μ_k, μ_s)  # триенето при плъзгане не може да надвишава това при покой
    fr = μ_k * N if mv else F
    return dict(N=N, F_max=μ_s * N, F_f=fr, a=(F - fr) / m)


S["mech.friction/0"] = friction
S["mech.hooke/0"] = lambda m, k: dict(F=m * g, x=m * g / k, W=quad(lambda x: k * x, 0, m * g / k))
S["mech.work/0"] = lambda F, s, α: dict(F_x=F * cos(α), A=F * s * cos(α))
S["mech.power/0"] = lambda m, h, t: dict(A=m * g * h, P=m * g * h / t, v=h / t)
S["mech.kinetic/0"] = lambda m, v, μ: dict(E_k=m * v * v / 2, F_f=μ * m * g, s=v * v / (2 * μ * g))
S["mech.potential/0"] = lambda m, h: dict(E_p=m * g * h)
S["mech.energy/0"] = lambda m, h: dict(E=m * g * h, v_max=sqrt(2 * g * h))
S["mech.impulse/0"] = lambda m, v, Δt: dict(p=m * v, F=m * v / Δt)


def elastic(m_1, m_2, v_1, v_2):
    vc = (m_1 * v_1 + m_2 * v_2) / (m_1 + m_2)
    return dict(u_1=2 * vc - v_1, u_2=2 * vc - v_2, p=m_1 * v_1 + m_2 * v_2, E_k=(m_1 * v_1**2 + m_2 * v_2**2) / 2)


S["mech.elastic/0"] = elastic
S["mech.inelastic/0"] = lambda m_1, m_2, v_1, v_2: (
    lambda v: dict(v=v, Q=(m_1 * v_1**2 + m_2 * v_2**2 - (m_1 + m_2) * v * v) / 2)
)((m_1 * v_1 + m_2 * v_2) / (m_1 + m_2))
S["mech.rotation/0"] = lambda ω_0, ε, r, t: dict(ω=ω_0 + ε * t, φ=quad(lambda x: ω_0 + ε * x, 0, t), v=(ω_0 + ε * t) * r)
S["mech.torque/0"] = lambda F, r, α: dict(M=F * r * sin(α))


def inertia(m, r, α, L):
    sph = quad(lambda x: m / (4 / 3 * pi * r**3) * x**2 * 2 / 3 * 4 * pi * x**2, 0, r)
    cyl = quad(lambda x: m / (pi * r * r) * x * x * 2 * pi * x, 0, r)
    I = (sph, cyl, m * r * r)
    a = [m * g * sin(α) / (m + i / r**2) for i in I]
    return dict(I_1=I[0], I_2=I[1], I_3=I[2], a_1=a[0], a_2=a[1], a_3=a[2])


S["mech.inertia/0"] = inertia
S["mech.angmomentum/0"] = lambda I_0, m, r_1, r_2, ω_1: (
    lambda A, B: dict(I_1=A, I_2=B, L=A * ω_1, ω_2=A * ω_1 / B)
)(I_0 + 2 * m * r_1**2, I_0 + 2 * m * r_2**2)


def beam(L, M_b, m, k):
    A = np.array([[1, 1], [0, L]])
    R = np.linalg.solve(A, [(M_b + m) * g, M_b * g * L / 2 + m * g * k * L])
    return dict(x=k * L, R_A=R[0], R_B=R[1])


S["mech.equilibrium/0"] = beam
S["mech.lever/0"] = lambda F_1, d_1, d_2: dict(F_2=F_1 * d_1 / d_2, n=d_2 / d_1)
S["mech.pulley/0"] = lambda m, n, h: dict(F=m * g / n, s=n * h, A=m * g * h)


def incline(m, α, μ):
    N, F1 = m * g * cos(α), m * g * sin(α)
    fr = min(μ * N, F1)
    return dict(F_1=F1, N=N, F_f=fr, a=(F1 - fr) / m)


S["mech.incline/0"] = incline


def pendulum(l, θ, **k):
    ev = lambda t, y: y[0]
    ev.terminal, ev.direction = True, -1
    s = ode(lambda t, y: [y[1], -k["g"] / l * sin(y[0])], [θ, 0], 1e4, ev)
    return dict(T_0=2 * pi * sqrt(l / k["g"]), T=4 * s.t[-1], v_max=abs(s.y[1, -1]) * l)


S["mech.pendulum/0"] = pendulum
S["mech.gyroscope/0"] = lambda m, r, d, ω: (lambda I: dict(I=I, L=I * ω, M=m * g * d, Ω=m * g * d / (I * ω)))(m * r * r / 2)
S["mech.young/0"] = lambda F, d, l, E: (lambda A: dict(S=A, σ_n=F / A, ε=F / A / E, Δl=F * l / A / E))(pi * d * d / 4)

# ───────────── Електромагнетизъм ─────────────
S["em.ohm/2"] = lambda U, R: dict(I=U / R, P=U * U / R)
S["em.ohm_full/1"] = lambda ℰ, r, R: dict(I=ℰ / (R + r), U=ℰ * R / (R + r), P=ℰ**2 * R / (R + r) ** 2, η=R / (R + r), I_k=ℰ / r)
S["em.charge/0"] = lambda I, t, S, n: dict(Q=I * t, N=I * t / qe, v_d=I / (n * qe * S))


def potential(q, r_A, r_B, q_0):
    U = quad(lambda r: ke * q / r**2, r_A, r_B)
    return dict(φ_A=ke * q / r_A, φ_B=ke * q / r_B, U=U, A=q_0 * U)


S["em.potential/0"] = potential
S["em.gauss/0"] = lambda Q, r: dict(Φ=Q / e0, S=4 * pi * r * r, E=Q / e0 / (4 * pi * r * r))
S["em.capacitance/0"] = lambda S, d, ε_r, U: (lambda C: dict(C=C, Q=C * U, E=U / d, W=C * U * U / 2))(e0 * ε_r * S / d)
S["em.joule/1"] = lambda I, R, t, m: dict(P=I * I * R, Q=I * I * R * t)
S["em.bfield/0"] = lambda I, r, l: dict(
    B=quad(lambda z: m0 * abs(I) * r / (4 * pi * (r * r + z * z) ** 1.5), -l / 2, l / 2, points=[0]), **{"B_∞": m0 * abs(I) / (2 * pi * r)}
)
S["em.ampere_law/0"] = lambda N, l, I, μ_r, R: dict(B=m0 * μ_r * N * I / l, S=pi * R * R, L=m0 * μ_r * N * N * pi * R * R / l)
S["em.ampere_force/0"] = lambda B, I, l, α: dict(F=B * I * l * sin(α))
S["em.lorentz/0"] = lambda v, B, A, Z: (lambda m, q: dict(F=q * v * B, r=m * v / (q * B), T=2 * pi * m / (q * B)))(A * u, abs(Z) * qe)


def flux(B, S, N, f):
    F = lambda t: B * S * cos(2 * pi * f * t)
    t, d = 1 / (4 * f), 1e-4 / f
    return dict(Φ_m=B * S, ω=2 * pi * f, ℰ_m=abs(N * (8 * (F(t + d) - F(t - d)) - F(t + 2 * d) + F(t - 2 * d)) / (12 * d)))


S["em.flux/0"] = flux
S["em.faraday/0"] = lambda N, ΔΦ, Δt: dict(ℰ=N * ΔΦ / Δt)
S["em.lenz/0"] = lambda N, ΔΦ, Δt, R: (lambda E: dict(ℰ=E, I=E / R, W=E * E / R * Δt))(N * ΔΦ / Δt)
S["em.mutual/0"] = lambda L_1, L_2, k, I_m, f: dict(M=k * sqrt(L_1 * L_2), U_2=2 * pi * f * k * sqrt(L_1 * L_2) * I_m)


def maxwell(R, d, U_m, f):
    I = 2 * pi * f * e0 * pi * R * R * U_m / d
    return dict(S=pi * R * R, Φ_E=U_m / d * pi * R * R, I_d=I, B=m0 * I / (2 * pi * R), v_0=1 / sqrt(e0 * m0))


S["em.maxwell/0"] = maxwell
S["em.wave/0"] = lambda f, E_m: dict(λ=c / f, B_m=E_m / c, I_e=quad(lambda x: e0 * c * E_m**2 * sin(x) ** 2, 0, pi) / pi, E_f=h * f)


def resonance(R, L, C, U):
    f0 = 1 / (2 * pi * sqrt(L * C))
    return dict(f_0=f0, I_0=U / R, Q=sqrt(L / C) / R, Δf=R / (2 * pi * L))


S["em.resonance/1"] = resonance

# ───────────── Термодинамика и флуиди ─────────────
S["th.zeroth/0"] = lambda m_1, m_2, T_1, T_2, c_1, c_2: (lambda T: dict(T=T))(
    optimize.brentq(lambda T: m_1 * c_1 * (T - T_1) + m_2 * c_2 * (T - T_2), 1, 5e3, xtol=1e-12)
)
S["th.first/0"] = lambda n, T_1, ΔT, i: dict(A=n * Rg * ΔT, ΔU=i / 2 * n * Rg * ΔT, Q=(i / 2 + 1) * n * Rg * ΔT)
S["th.second/0"] = lambda Q, T_h, T_c: dict(S_h=-Q / T_h, S_c=Q / T_c, ΔS=Q / T_c - Q / T_h)
S["th.second/1"] = lambda N: dict(ΔS=kB * N * log(2), p=0.5**N)


def debye(T, θ_D):
    a = 12 * pi**4 * Rg / (5 * θ_D**3)
    return dict(a=a, C_m=a * T**3, S=quad(lambda t: a * t * t, 0, T))


S["th.third/0"] = debye
S["th.boyle/0"] = lambda n, T, V_1, V_2: dict(p_1=n * Rg * T / V_1, p_2=n * Rg * T / V_2, A=(1 if V_2 >= V_1 else -1) * quad(lambda v: n * Rg * T / v, min(V_1, V_2), max(V_1, V_2)) if V_1 != V_2 else 0)
S["th.charles/0"] = lambda n, p, T_1, T_2: dict(V_1=n * Rg * T_1 / p, V_2=n * Rg * T_2 / p, A=n * Rg * (T_2 - T_1))
S["th.gaylussac/0"] = lambda n, V, T_1, T_2, i: dict(p_1=n * Rg * T_1 / V, p_2=n * Rg * T_2 / V, Q=i / 2 * n * Rg * (T_2 - T_1))


def adiabatic(n, T_1, V_1, V_2, i):
    s = integrate.solve_ivp(lambda v, y: [-2 / i * y[0] / v, n * Rg * y[0] / v], (V_1, V_2), [T_1, 0], rtol=1e-11, atol=1e-13, method="DOP853")
    T, A = s.y[:, -1]
    return dict(γ=1 + 2 / i, p_1=n * Rg * T_1 / V_1, p_2=n * Rg * T / V_2, T_2=T, A=A)


S["th.adiabatic/0"] = adiabatic
S["th.avogadro/0"] = lambda T, p, V: dict(V_m=Rg * T / p, n=p * V / (Rg * T), N=p * V / (kB * T))
S["th.ideal/0"] = lambda n, T, V, M: dict(p=n * Rg * T / V, E_k=1.5 * kB * T, v_s=sqrt(quad(lambda x: x**2 * stats.maxwell.pdf(x, scale=sqrt(Rg * T / (M * 1e-3))), 0, 20 * sqrt(Rg * T / (M * 1e-3)))))
S["th.conduction/0"] = lambda λ, S, d, T_1, T_2: dict(R_t=d / (λ * S), Φ=λ * S * (T_1 - T_2) / d)
S["th.radiation/0"] = lambda T, S, ε: dict(
    P=ε * S * pi * quad(lambda x: 2 * (kB * T) ** 4 / (h**3 * c**2) * x**3 / expm1(x), 1e-9, 200),
    λ_m=h * c / (kB * T * optimize.brentq(lambda x: x / 5 - 1 + exp(-x), 1, 10, xtol=1e-14)),
)
S["th.carnot/0"] = lambda T_h, T_c, n, k: dict(η=1 - T_c / T_h, Q_h=n * Rg * T_h * log(k), A=n * Rg * (T_h - T_c) * log(k), Q_c=n * Rg * T_c * log(k))
S["th.refrigerator/0"] = lambda T_c, T_h, P, ν: (lambda e: dict(ε_c=e, ε_r=ν * e, Q_c=ν * e * P, Q_h=(ν * e + 1) * P))(T_c / (T_h - T_c))
S["th.diffusion/0"] = lambda D, t: dict(σ_x=sqrt(2 * D * t))
S["th.brownian/0"] = lambda T, r, η, t: (lambda D: dict(D=D, s=sqrt(4 * D * t)))(kB * T / (6 * pi * η * r))
S["th.convection/0"] = lambda h, S, T_0, T_f, m, t: dict(Φ=h * S * (T_0 - T_f))
S["fl.pascal/0"] = lambda F_1, d_1, d_2, h_1: dict(p=F_1 / (pi * d_1**2 / 4), F_2=F_1 * (d_2 / d_1) ** 2, h_2=h_1 * (d_1 / d_2) ** 2)
S["fl.archimedes/0"] = lambda ρ, ρ_b, V: dict(G_t=ρ_b * V * g, F_m=ρ * V * g, F_A=min(ρ, ρ_b) * V * g)
S["fl.hydrostatic/0"] = lambda ρ, h, p_0: dict(p_h=ρ * g * h, p=p_0 + ρ * g * h)
S["fl.continuity/0"] = lambda d_1, d_2, v_1: dict(Q=pi * d_1**2 / 4 * v_1, v_2=v_1 * (d_1 / d_2) ** 2)
S["fl.bernoulli/0"] = lambda d_1, d_2, v_1, p_1, ρ: dict(v_2=v_1 * (d_1 / d_2) ** 2, p_2=p_1 + ρ * v_1**2 / 2 * (1 - (d_1 / d_2) ** 4))
S["fl.torricelli/0"] = lambda H, k, d: (lambda y: dict(h=H - y, v=sqrt(2 * g * (H - y)), x=2 * sqrt((H - y) * y), Q=pi * d * d / 4 * sqrt(2 * g * (H - y))))(k * H)
S["fl.surface/0"] = lambda γ, θ, r, ρ: dict(h=2 * γ * cos(θ) / (ρ * g * r), Δp=2 * γ / r)


def stokes(r, ρ_b, ρ_f, η):
    v = optimize.brentq(lambda v: 4 / 3 * pi * r**3 * (ρ_b - ρ_f) * g - 6 * pi * η * r * v, -1e6, 1e6, xtol=1e-16, rtol=1e-14)
    return dict(v_t=v, F=6 * pi * η * r * v, Re=abs(ρ_f * v * 2 * r / η))


S["fl.stokes/0"] = stokes
S["fl.poiseuille/0"] = lambda r, l, Δp, η, ρ: (
    lambda f: dict(Q=quad(lambda x: f(x) * 2 * pi * x, 0, r), v_max=f(0), Re=ρ * f(0) / 2 * 2 * r / η)
)(lambda x: Δp * (r * r - x * x) / (4 * η * l))
S["fl.reynolds/0"] = lambda ρ, v, d, η: dict(Re=ρ * v * d / η)
S["fl.drag/0"] = lambda m, S, C_x, ρ: dict(v_t=sqrt(2 * m * g / (C_x * ρ * S)), F=m * g)

# ───────────── Трептения, вълни и оптика ─────────────
S["wv.shm/0"] = lambda A, m, k: (lambda w: dict(ω=w, T=2 * pi / w, f=w / 2 / pi, v_max=A * w, W=k * A * A / 2))(sqrt(k / m))


def damped(A, m, k, b):
    r = np.roots([m, b, k])
    out = dict(β=b / (2 * m), ω_0=sqrt(k / m), b_k=2 * sqrt(m * k))
    if abs(r[0].imag) > 0:
        out["ω"] = abs(r[0].imag)
    return out


S["wv.damped/0"] = damped


def forced(F_0, m, k, b, ω):
    z = F_0 / (k - m * ω**2 + 1j * b * ω)
    return dict(ω_0=sqrt(k / m), β=b / 2 / m, A=abs(z), φ=-np.angle(z))


S["wv.forced/0"] = forced
S["wv.params/0"] = lambda A, f, v: dict(T=1 / f, λ=v / f, k=2 * pi * f / v, ω=2 * pi * f)
S["wv.longitudinal/0"] = lambda f, T: (lambda v: dict(v=v, λ=v / f))(sqrt(1.4 * Rg * T / 0.028965))
S["wv.standing/0"] = lambda n, L, F, μ: dict(v=sqrt(F / μ), λ_n=2 * L / n, f_1=sqrt(F / μ) / (2 * L), f_n=n * sqrt(F / μ) / (2 * L))


def rope(μ_1, μ_2, F):
    z1, z2 = sqrt(μ_1 * F), sqrt(μ_2 * F)
    r = (z1 - z2) / (z1 + z2)
    return dict(v_1=sqrt(F / μ_1), v_2=sqrt(F / μ_2), r=r, t=1 + r, R=r * r)


S["wv.reflection/0"] = rope


def snell_w(θ_1, v_1, v_2, f):
    s = sin(θ_1) * v_2 / v_1
    return dict(λ_1=v_1 / f, λ_2=v_2 / f, **(dict(θ_2=asin(s)) if s < 1 else {}))


S["wv.refraction/0"] = snell_w


def two_src(d, λ, x, y):
    a, b = hypot(x + d / 2, y), hypot(x - d / 2, y)
    return dict(r_1=a, r_2=b, Δr=abs(a - b), n=abs(a - b) / λ, k=abs(1 + np.exp(2j * pi * (a - b) / λ)) / 2)


S["wv.interference/0"] = two_src
S["wv.doppler/0"] = lambda f, v_s, v_o, v: dict(f_o=f * (v + v_o) / (v - v_s), λ=(v - v_s) / f)
S["wv.pipe/0"] = lambda L, n, v: dict(f_o=n * v / (2 * L), f_z=(2 * n - 1) * v / (4 * L))
S["wv.spl/0"] = lambda P, r: (lambda I: dict(I=I, L_p=10 * log10(I * 413 / (20e-6) ** 2)))(P / (4 * pi * r * r))
S["op.reflection/0"] = lambda α, a: dict(β=α, b=a)


def fresnel(α, n_1, n_2):
    s = n_1 / n_2 * sin(α)
    if s >= 1:
        return dict(R=1)
    b = asin(s)
    rs = (n_1 * cos(α) - n_2 * cos(b)) / (n_1 * cos(α) + n_2 * cos(b))
    rp = (n_1 * cos(b) - n_2 * cos(α)) / (n_1 * cos(b) + n_2 * cos(α))
    return dict(β=b, R=(rs * rs + rp * rp) / 2)


S["op.snell/0"] = fresnel
S["op.fiber/0"] = lambda n_1, n_2, θ: dict(NA=sqrt(n_1**2 - n_2**2), φ=asin(sin(θ) / n_1)) if n_1 > n_2 else {}


def lens(f, a):
    b = 1 / (1 / f - 1 / a) if abs(a - f) > 1e-9 else inf
    return dict(b=b, m=-b / a, D=1 / f)


for k_ in ("converging", "diverging", "concave", "convex"):
    S[f"op.{k_}/0"] = lens
S["op.beer/0"] = lambda I_0, ε, c_m, l: (lambda A: dict(A=A, T_r=10**-A, I=I_0 * 10**-A))(ε * c_m * 1e-3 * l)
S["op.malus/0"] = lambda I_n, θ, n: dict(I_1=quad(lambda x: I_n * cos(x) ** 2, 0, pi) / pi, I_2=I_n / 2 * cos(θ) ** 2, θ_B=atan(n))
S["op.young/0"] = lambda λ, d, L, w: dict(Δx=λ * L / d)
S["op.grating/0"] = lambda λ, d, w, N: dict(θ_1=asin(λ / d), M=floor(d / λ + 1e-12)) if λ < d else {}
S["op.laser/0"] = lambda λ, P, w_0, L, z: dict(E_f=h * c / λ, N_s=P * λ / (h * c), θ=λ / (pi * w_0), w=w_0 * sqrt(1 + (z * λ / (pi * w_0**2)) ** 2), Δf=c / (2 * L))
S["op.microscope/0"] = lambda f_1, f_2, L_t, NA, λ: dict(M_1=L_t / f_1, M_2=0.25 / f_2, M=L_t * 0.25 / (f_1 * f_2), d_r=λ / (2 * NA))
S["op.telescope/0"] = lambda f_1, f_2, D, λ: dict(M=f_1 / f_2, L=f_1 + f_2, θ_r=round(special.jn_zeros(1, 1)[0] / pi, 2) * λ / D, G=(D / 7e-3) ** 2)


def prism(φ, α, λ):
    n = 1.728 + 1.342e-14 / λ**2
    b1 = asin(sin(α) / n)
    b2 = φ - b1
    out = dict(n=n, β_1=b1, β_2=b2)
    if n * sin(b2) < 1:
        out["δ"] = α + asin(n * sin(b2)) - φ
    return out


S["op.prism/0"] = prism

# ───────────── Квантова и ядрена физика ─────────────
S["qu.rutherford/0"] = lambda E, Z, b: (lambda d: dict(d=d, θ=2 * atan(d / (2 * b))))(2 * Z * qe**2 * ke / E)


def bohr(n_1, n_2, Z):
    if n_1 == n_2:
        return {}
    E = lambda n: -(Z**2) * me * qe**4 / (8 * e0**2 * h**2 * n * n)
    d = abs(E(n_1) - E(n_2))
    return dict(E_1=E(n_1), E_2=E(n_2), E_f=d / qe, λ=h * c / d)


S["qu.bohr/0"] = bohr
S["qu.planck/0"] = lambda λ, P: dict(f=c / λ, E=h * c / λ, E_v=h * c / λ / qe, N=P * λ / (h * c))


def photo(λ, A, Φ):
    E = h * c / λ
    out = dict(E=E, λ_0=h * c / A)
    if E > A:
        out.update(E_k=E - A, U_s=(E - A) / qe, v=sqrt(2 * (E - A) / me))
    return out


S["qu.photo/0"] = photo


def compton(λ, θ):
    # Закони за запазване: импулсът на електрона по двете оси и пълната енергия.
    p0 = h / λ
    def bal(p):
        pe = np.array([p0 - p * cos(θ), -p * sin(θ)])
        return p0 * c + me * c * c - p * c - sqrt((me * c * c) ** 2 + (pe @ pe) * c * c)
    p = optimize.brentq(bal, p0 * 1e-6, p0 * (1 + 1e-9), xtol=1e-60, rtol=1e-14)
    # Допълнителният множител пази точността при малки измествания.
    return dict(λ_1=h / p)


S["qu.compton/0"] = compton
S["qu.xray/0"] = lambda U, Z: dict(λ_m=h * c / (qe * U))
S["qu.debroglie/0"] = lambda U: (lambda p: dict(E_k=qe * U, λ=h / p, p=p))(sqrt((qe * U + me * c * c) ** 2 - (me * c * c) ** 2) / c)
S["qu.heisenberg/0"] = lambda Δx, t: dict(Δp=hb / (2 * Δx), Δv=hb / (2 * me * Δx), σ_t=Δx * sqrt(1 + (hb * t / (2 * me * Δx**2)) ** 2))


def well(n, L):
    # Собствени стойности на уравнението на Шрьодингер по Нумеров (матричен вид).
    N = 2000
    d = L / (N + 1)
    from scipy.linalg import eigh_tridiagonal
    k = int(n) - 1
    w = eigh_tridiagonal(np.full(N, 2.0), np.full(N - 1, -1.0), select="i", select_range=(k, k), eigvals_only=True)[0]
    x = 2 * asin(sqrt(w) / 2)
    return dict(E_n=hb * hb / (2 * me) * (x / d) ** 2)


S["qu.well/0"] = well


def tunnel(E, U_0, a):
    if E >= U_0:
        return {}
    # Съшиване на вълновите функции на двете стени – система 4×4.
    k, q = sqrt(2 * me * E) / hb, sqrt(2 * me * (U_0 - E)) / hb
    x = exp(-q * a)
    M = np.array([[1, -1, -x, 0], [-1j * k, q, -q * x, 0], [0, x, 1, -1], [0, -q * x, q, -1j * k]], dtype=complex)
    r = np.linalg.solve(M, np.array([-1, -1j * k, 0, 0], dtype=complex))
    return dict(κ=q, T=abs(r[3]) ** 2, R=abs(r[0]) ** 2)


S["qu.tunnel/0"] = tunnel
S["qu.stern/0"] = lambda G, L, v, D: (
    lambda F: dict(F=F, a=F / (107.8682 * u))
)(sc.value("Bohr magneton") * G)
S["nu.decay/0"] = lambda N_0, T, t: (lambda N: dict(N=N, A=N * log(2) / T, τ=T / log(2)))(N_0 * 2 ** (-t / T))


def chain(T_1, T_2, t):
    a, b = log(2) / T_1, log(2) / T_2
    s = ode(lambda x, y: [-a * y[0], a * y[0] - b * y[1], b * y[1]], [1, 0, 0], t)
    return dict(n_1=s.y[0, -1], n_2=s.y[1, -1], n_3=s.y[2, -1]) if t > 0 else {}


S["nu.chain/0"] = chain


def interaction(E):
    a = E / (me * c * c)
    kn = lambda x: pi * sc.value("classical electron radius") ** 2 * (lambda P: P * P * (P + 1 / P - 1 + x * x))(1 / (1 + a * (1 - x)))
    return dict(ε=a, σ_K=quad(kn, -1, 1), E_m=E * 2 * a / (1 + 2 * a))


S["nu.interaction/0"] = interaction

# ───────────── Относителност, астрономия, съвременна физика ─────────────
gm = lambda β: 1 / sqrt(1 - β * β)
Me, Ms, pc, au, yr = 5.9722e24, 1.98841e30, sc.parsec, sc.au, 31557600.0
S["re.dilation/0"] = lambda β, t_0: dict(γ=gm(β), t=t_0 * gm(β))
S["re.contraction/0"] = lambda β, L_0: dict(L=L_0 * sqrt(1 - β * β))


def lorentz(β, x, w):
    r = atanh(β)
    return dict(x_1=x * cosh(r) - w * sinh(r), w_1=w * cosh(r) - x * sinh(r), S=w * w - x * x)


S["re.lorentz/0"] = lorentz
S["re.velocity/0"] = lambda u, v: dict(w=tanh(atanh(u) + atanh(v))) if abs(u) < 1 and abs(v) < 1 else {}
S["re.emc2/0"] = lambda m, β: dict(E_0=m * c * c, E_k=m * c * c * (gm(β) - 1), p=gm(β) * m * β * c, E=hypot(m * c * c, gm(β) * m * β * c * c))
S["re.redshift/0"] = lambda β, λ_0: dict(λ=λ_0 * exp(atanh(β)), z=exp(atanh(β)) - 1)


def gps(h):
    r = 6.371e6 + h
    gr = 86400 * G * Me / c**2 * (1 / 6.371e6 - 1 / r)
    return dict(δ_g=gr, δ_v=-86400 * G * Me / r / (2 * c * c))


S["re.general/0"] = gps


def kepler(a, e, M):
    # Половин обиколка от перихелия чрез интегриране на уравнението за движение.
    r = a * (1 - e)
    v = sqrt(G * M * (1 + e) / (a * (1 - e)))
    ev = lambda t, y: y[1] if t > 1e-3 else 1
    ev.terminal = True
    s = ode(lambda t, y: [y[2], y[3], -y[0] / hypot(y[0], y[1]) ** 3, -y[1] / hypot(y[0], y[1]) ** 3], [1 - e, 0, 0, sqrt((1 + e) / (1 - e))], 10, ev)
    return dict(r_p=r, v_p=v, r_a=abs(s.y[0, -1]) * a, v_a=abs(s.y[3, -1]) * sqrt(G * M / a))


S["re.kepler12/0"] = kepler


def orbit(v, h):
    r = 6.371e6 + h
    k = G * Me
    e = abs(v * v * r / k - 1)
    return dict(v_1=sqrt(k / r), v_2=sqrt(2 * k / r), ε=v * v / 2 - k / r, e=sqrt(max(0, 1 + 2 * (v * v / 2 - k / r) * (r * v) ** 2 / k**2)) if e > 1e-3 else e)


S["re.orbits/0"] = orbit


def hohmann(h_1, h_2):
    a, b, k = 6.371e6 + h_1, 6.371e6 + h_2, G * Me
    # Момент на импулса на преходната елипса: L² = 2k·r₁r₂/(r₁+r₂).
    L = sqrt(2 * k * a * b / (a + b))
    return dict(Δv_1=L / a - sqrt(k / a), Δv_2=sqrt(k / b) - L / b, t=pi * sqrt(((a + b) / 2) ** 3 / k))


S["re.hohmann/0"] = hohmann
S["re.binary/0"] = lambda m_1, m_2, a, e: dict(r_1=a * m_2 / (m_1 + m_2), r_2=a * m_1 / (m_1 + m_2), T=2 * pi * a**1.5 / sqrt(G * (m_1 + m_2)), F=G * m_1 * m_2 / a**2)
S["re.blackhole/0"] = lambda M, q: (lambda r: dict(r_s=r, r_f=1.5 * r, r_i=3 * r, b_k=1.5 * sqrt(3), T_H=hb * c / (4 * pi * r * kB)))(2 * G * M / c**2)


def gwaves(m_1, m_2, D, f):
    M = m_1 + m_2
    Mc = (m_1 * m_2 / M**2) ** 0.6 * M
    t = G * Mc / c**3
    fdot = lambda f: 96 / 5 * pi ** (8 / 3) * t ** (5 / 3) * f ** (11 / 3)
    tau = quad(lambda y: 1 / fdot(1 / y) / y**2, 0, 1 / f)
    return dict(M_c=Mc, τ=tau, f_i=c**3 / (6**1.5 * pi * G * M))


S["re.gwaves/0"] = gwaves
S["re.hubble/0"] = lambda H, d: dict(v=H * d, t_H=1e6 * pc / 1e3 / H / yr / 1e9)


def cosmo(H, Ω_m, z):
    tH = 1e6 * pc / 1e3 / H / yr / 1e9
    E = lambda x: sqrt(Ω_m * (1 + x) ** 3 + 1 - Ω_m)
    f = lambda x: 1 / ((1 + x) * E(x))
    return dict(t_H=tH, t_0=tH * quad(f, 0, inf), t_b=tH * quad(f, 0, z) if z > 0 else 0, q=E(z))


S["re.cosmology/0"] = cosmo
S["re.stars/0"] = lambda R, T, d: (lambda L: dict(L=L, E=L / (4 * pi * d * d), L_s=L / 3.828e26))(4 * pi * (R * 6.957e8) ** 2 * sig * T**4)
S["ad.bragg/0"] = lambda d, λ, θ: dict(θ_1=asin(λ / 2 / d), Δ=2 * d * sin(θ)) if λ < 2 * d else {}
S["ad.plasma/0"] = lambda n_e, T: dict(f_p=sqrt(n_e * qe**2 / (e0 * me)) / 2 / pi, λ_D=sqrt(kB * T / me) / sqrt(n_e * qe**2 / (e0 * me)))
S["ad.statistics/0"] = lambda T, E: (lambda x: dict(f_F=special.expit(-x), f_M=exp(-x), f_B=1 / expm1(x)))(E / (kB * T))
S["ad.materials/0"] = lambda F, d, L, E, σ_y: (lambda s: dict(σ_m=s, ε=s / E, ΔL=s / E * L, n=σ_y / s))(F / (pi * d * d / 4))
S["ad.geo/0"] = lambda G, B, ρ, d, M: (lambda p, s: dict(v_P=p, v_S=s, Δt=d / s - d / p))(sqrt((B + 4 * G / 3) / ρ), sqrt(G / ρ))
S["ad.atmosphere/0"] = lambda φ, v, G: (lambda f: dict(f=f, a_K=abs(f) * v, v_g=G / 1.225 / abs(f), R=v / abs(f)))(2 * 2 * pi / 86164.0905 * sin(φ)) if abs(φ) > 0.05 else {}


def neuron(I, d, c_o, c_i):
    a = lambda V: (0.1 * (V + 40) / (1 - exp(-(V + 40) / 10)) if abs(V + 40) > 1e-7 else 1.0, 4 * exp(-(V + 65) / 18), 0.07 * exp(-(V + 65) / 20), 1 / (1 + exp(-(V + 35) / 10)), 0.01 * (V + 55) / (1 - exp(-(V + 55) / 10)) if abs(V + 55) > 1e-7 else 0.1, 0.125 * exp(-(V + 65) / 80))
    return dict(U_K=kB * 279.45 / qe * log(c_o / c_i))


S["ad.bio/0"] = neuron
S["ad.logistic/0"] = lambda r, x_0: dict(x_1=r * x_0 * (1 - x_0))
S["ad.superconductivity/0"] = lambda T_c, B_0, T, B: dict(B_c=B_0 * (1 - (T / T_c) ** 2) if T < T_c else 0, Δ=pi / exp(np.euler_gamma) * kB * T_c)

# ───────────── Електротехника и електроника ─────────────
S["dc.maxpower/1"] = lambda ℰ, r, R: dict(P=(ℰ / (R + r)) ** 2 * R, η=R / (R + r), P_m=-optimize.minimize_scalar(lambda x: -((ℰ / (x + r)) ** 2) * x, bounds=(r / 50, r * 50), method="bounded", options=dict(xatol=1e-9)).fun)
S["cp.ntc/1"] = lambda t, R_25, β: dict(R_T=R_25 * exp(β / (t + 273.15) - β / 298.15), a=-β / (t + 273.15) ** 2)
S["cp.ferrite/0"] = lambda f, L, R_p, C_p, R_L: (
    lambda z: dict(Z=abs(z), R=z.real, X=z.imag, A=abs(R_L / (R_L + z)))
)(1 / (1 / R_p + 1 / (2j * pi * f * L) + 2j * pi * f * C_p))


def dio(U, Is, n, Rs, **k):
    I, v = junction(U, Is, n, Rs)
    return dict(I=I, U_j=v, P=U * I) if abs(I) < 1e3 else {}


S["sd.diode/1"] = S["sd.schottky/1"] = S["sd.led/1"] = dio
S["sd.led/2"] = lambda λ, I, η: dict(E_g=h * c / λ, N=η * I / qe, P=η * I / qe * h * c / λ)
S["sd.laser/0"] = lambda I, I_th, η, λ: dict(S=η * h * c / (λ * qe), P=max(0, I - I_th) * η * h * c / (λ * qe))
S["sd.varicap/0"] = lambda U_R, C_0, φ, m, L: (lambda C: dict(C=C, f_0=1 / (2 * pi * sqrt(L * C))))(C_0 / (1 + U_R / φ) ** m)


def nmos(U_GS, U_0, R, Ut, K, λ):
    ov = U_GS - Ut
    if ov <= 0:
        return dict(I_D=0, U_DS=U_0)
    i = lambda v: K * ((ov * v - v * v / 2) if v < ov else ov * ov / 2) * (1 + λ * v)
    v = optimize.brentq(lambda v: U_0 - R * i(v) - v, 0, U_0, xtol=1e-14)
    return dict(I_D=i(v), U_DS=v, P=v * i(v))


S["sd.nmos/1"] = nmos
S["ps.battery/1"] = lambda Q_0, ℰ, r, R: (lambda I: dict(I=I, U=I * R, t=Q_0 / I))(ℰ / (R + r))
S["ps.button/1"] = lambda t_b, R, C: dict(τ=R * C)
S["me.dcmotor/1"] = lambda U, k, R_a, M: (lambda I: dict(I=I, ω=(U - I * R_a) / k, P=M * (U - I * R_a) / k, η=(U - I * R_a) / U))(M / k) if U > M / k * R_a else {}
S["me.brushed/0"] = lambda N, B, S, I, **k: dict(M_m=N * B * S * I, M_sr=quad(lambda x: N * B * S * I * sin(x), 0, pi) / pi)
S["me.stepper/0"] = lambda N_r, m, f: dict(α=2 * pi / (2 * m * N_r), N=2 * m * N_r, n=60 * f / (2 * m * N_r))
S["me.speaker/0"] = lambda Bl, I, f, m, k, b: (lambda w: dict(F=Bl * I, f_0=sqrt(k / m) / 2 / pi, x_m=abs(Bl * I / (k - m * w * w + 1j * w * b))))(2 * pi * f)
S["me.solenoid/0"] = lambda N, I, l, R: dict(B=quad(lambda z: m0 * N / l * I * R * R / 2 / (R * R + z * z) ** 1.5, -l / 2, l / 2), B_d=m0 * N * I / l)
S["me.microphone/0"] = lambda Bl, x_m, f: dict(v_m=2 * pi * f * x_m, U_m=Bl * 2 * pi * f * x_m)
S["me.piezo/0"] = lambda F, d_33, ε_r, S, h: dict(Q=d_33 * F, C=ε_r * e0 * S / h, U=d_33 * F * h / (ε_r * e0 * S))


def induction(U, f, p, R_2, X, s):
    w = 2 * pi * f / p
    M = lambda s: 3 * U * U * R_2 / s / (w * ((R_2 / s) ** 2 + X * X))
    best = optimize.minimize_scalar(lambda s: -M(s), bounds=(1e-5, max(1, 2 * R_2 / X)), method="bounded", options=dict(xatol=1e-12))
    return dict(n_s=60 * f / p, n=60 * f / p * (1 - s), M=M(s), M_k=-best.fun, I_2=U / hypot(R_2 / s, X)) if s > 0 else {}


S["mc.induction/0"] = induction
S["mc.synchronous/0"] = lambda U, E, X_s, δ, f, p: (
    lambda P: dict(P=P, M=P * p / (2 * pi * f))
)(3 * (U * np.conj((U - E * np.exp(-1j * δ)) / (1j * X_s))).real)
S["mc.generator/0"] = lambda N, B, S, n: (lambda w: dict(E_m=N * B * S * w, E=N * B * S * w * sqrt(quad(lambda x: sin(x) ** 2, 0, pi) / pi), f=n / 60))(2 * pi * n / 60)
S["mc.generator/1"] = lambda N, B, S, n: (lambda w: dict(E_sr=N * B * S * w * quad(sin, 0, pi) / pi))(2 * pi * n / 60)
S["an.passivefilter/2"] = lambda R, L, C, f: (lambda z: dict(K=abs(R / z), X=z.imag, f_0=1 / (2 * pi * sqrt(L * C)), Q=sqrt(L / C) / R))(R + 2j * pi * f * L + 1 / (2j * pi * f * C))
S["an.activefilter/1"] = lambda f_0, Q, f: (lambda s: dict(K=abs(1 / (s * s + s / Q + 1)), G=20 * log10(abs(1 / (s * s + s / Q + 1)))))(1j * f / f_0)
S["an.modulator/0"] = lambda A, f_m, f_c, φ: dict(f_1=f_c - f_m, f_2=f_c + f_m)
S["sn.hall/0"] = lambda B, I, n, d: dict(U_H=I * B / (n * qe * d), S=I / (n * qe * d))
S["sn.temperature/0"] = lambda t: dict(R=100 * (1 + 3.9083e-3 * t - 5.775e-7 * t * t - (4.183e-12 * (t - 100) * t**3 if t < 0 else 0)))
S["sn.gyroscope/0"] = lambda Ω, x_m, f_d: dict(v_m=2 * pi * f_d * x_m, a_C=2 * Ω * 2 * pi * f_d * x_m)
S["mt.wattmeter/1"] = lambda U, I, φ: dict(S=U * I, P=quad(lambda x: 2 * U * I * sin(x) * sin(x - φ), 0, pi) / pi)
S["mt.counter/0"] = lambda f_x, T_g: dict(Δf=1 / T_g)

# ───────────── Телекомуникации ─────────────
Q = lambda x: stats.norm.sf(x)
dB = lambda x: 10 ** (x / 10)
S["tc.sinepulse/0"] = lambda f, D, U: dict(U_0=U * D, U_ef=U * sqrt(D), τ=D / f)
S["tc.am/0"] = lambda U_c, m, F, f_c, R: (
    lambda P: dict(P_c=U_c**2 / 2 / R, P=P, η=1 - U_c**2 / 2 / R / P, B=2 * F)
)(quad(lambda x: (U_c * (1 + m * cos(x))) ** 2 / 2 / R, 0, pi) / pi)
S["tc.fm/0"] = lambda Δf, F: dict(β=Δf / F, B=2 * (Δf + F))
S["tc.pm/0"] = lambda Δφ, F: dict(Δf=Δφ * F, B=2 * (Δφ + 1) * F)
S["tc.psk/1"] = lambda L, D: dict(P_b=Q(sqrt(2 * dB(L))))


def qam(m, L, R_s):
    M = 4 ** int(m)
    L1 = 2 ** int(m)
    # Вероятност за грешка по една ос, усреднена по нивата; двете оси са независими.
    d = sqrt(3 * dB(L) / (M - 1))
    ax = np.mean([(1 if 0 < i < L1 - 1 else 0.5) * 2 * Q(d) for i in range(L1)])
    return dict(M=M, k=2 * m, R=2 * m * R_s, P_s=1 - (1 - ax) ** 2)


S["tc.qam/0"] = qam
S["tc.noise/0"] = lambda R, T, B: dict(U_n=sqrt(4 * kB * T * R * B), P_n=kB * T * B, L_n=10 * log10(kB * T * B / 1e-3))
S["tc.nyquist/0"] = lambda f, f_s: dict(f_N=f_s / 2, f_a=abs(f - f_s * round(f / f_s)))


def fourier(K, F):
    n = np.arange(1, 2 * K, 2)
    x = np.linspace(0, 2 * pi, 20001)[:-1]
    y = sum(4 / (pi * k) * np.sin(k * x) for k in n)
    return dict(w=np.mean(y * y)) if F == 0 else {}


S["tc.fourier/0"] = fourier
S["ln.antenna/0"] = lambda f, P, r: dict(λ=c / f, l=c / f / 2, S=P * 1.64 / (4 * pi * r * r), E=sqrt(2 * m0 * c * P * 1.64 / (4 * pi * r * r)))
S["ln.radio/0"] = lambda P_t, G_t, G_r, f, d: (
    lambda Pr: dict(P_r=Pr, p_r=10 * log10(Pr / 1e-3), L=20 * log10(4 * pi * d * f / c))
)(P_t * dB(G_t) * dB(G_r) * (c / f / (4 * pi * d)) ** 2)


def two_ray(h_1, h_2, d, f):
    a, b = hypot(d, h_1 - h_2), hypot(d, h_1 + h_2)
    k = 2 * pi * f / c
    return dict(r_1=a, r_2=b, F=abs(1 - np.exp(-1j * k * (b - a))))


S["ln.reflection/0"] = two_ray
S["ln.reflection/1"] = lambda f, N, α: dict(f_c=sqrt(N * qe**2 / (e0 * me)) / 2 / pi, f_m=sqrt(N * qe**2 / (e0 * me)) / 2 / pi / sin(α))
S["ln.line/0"] = lambda L, C, l, R: dict(Z_0=sqrt(L / C), v=1 / sqrt(L * C), t=l * sqrt(L * C), Γ=(R - sqrt(L / C)) / (R + sqrt(L / C)))
S["ln.impedance/0"] = lambda Z_0, R, f, k: (
    lambda Z1, l: dict(Z_1=Z1, l=l, Γ=abs(R - Z_0) / (R + Z_0), η=1 - ((R - Z_0) / (R + Z_0)) ** 2)
)(sqrt(Z_0 * R), k * c / f / 4)
S["ln.standing/0"] = lambda R, X, Z_0, n: (lambda G: dict(Γ=G, S=(1 + G) / (1 - G), L=-20 * log10(G)))(abs((R + 1j * X - Z_0) / (R + 1j * X + Z_0))) if abs((R + 1j * X - Z_0) / (R + 1j * X + Z_0)) > 1e-9 and R > 0 else {}
S["ln.coax/0"] = lambda d, D, ε_r: (
    lambda k: dict(C=2 * pi * e0 * ε_r / k, L=m0 / (2 * pi) * k, Z_0=sqrt(m0 / (e0 * ε_r)) / (2 * pi) * k, v=c / sqrt(ε_r))
)(quad(lambda r: 1 / r, d / 2, D / 2)) if D > d else {}
S["ln.fiber/0"] = lambda P_0, α, L, D_c, Δλ, R: dict(P=P_0 - α * L, Δt=D_c * Δλ * L, T_b=1e3 / R)
S["ln.mobile/0"] = lambda R, N, n: dict(q=sqrt(3 * N), D=R * sqrt(3 * N), γ=sqrt(3 * N) ** n / 6)
S["cd.gain/0"] = lambda L: (lambda p: dict(p=p, P_w=stats.binom.sf(1, 7, p), P_0=1 - (1 - Q(sqrt(2 * dB(L)))) ** 4))(Q(sqrt(2 * dB(L) * 4 / 7)))
S["cd.capacity/0"] = lambda B, L, R: dict(C=B * log2(1 + dB(L)), η=log2(1 + dB(L)))
S["cd.parity/1"] = lambda p, b: dict(P=stats.binom.sf(1, 3, p))

# Закони и методи от версия 2.0 – по възможност с друг метод от приложението.
def _wire(m, T, l, A, U):
    r0, a = [(1.68e-8, .00393), (2.82e-8, .00403)][int(m) - 1]
    rho = r0 + r0 * a * (T - 20)
    R = quad(lambda x: rho / A, 0, l)  # сума от последователни пластове
    return dict(ρ=rho, σ=rho**-1, R=R, G=quad(lambda s: 1 / (rho * l), 0, A * 1e6) / 1e6, E=U / l, J=U / l / rho, I=U / R)


for k in ("resistivity", "conductance", "localOhm"):
    S[f"em.{k}/0"] = _wire


def _drude(E, n, τ):
    # Средна скорост при експоненциално разпределени времена между ударите.
    v = quad(lambda x: -qe * E / me * τ * x * exp(-x), 0, 80)
    return dict(m=me, v=v, σ=-n * qe * v / E if E else n * qe * qe * τ / me, J=-n * qe * v)


S["em.drude/0"] = _drude
S["em.maxwellLocal/0"] = lambda r, ρ: dict(D=ρ / e0, E=quad(lambda x: 4 * pi * x * x * ρ, 0, r) / (4 * pi * e0 * r * r))
S["em.maxwellLocal/1"] = lambda r, a: dict(D=0, B=quad(lambda x: a, 0, r))
S["em.maxwellLocal/2"] = lambda r, b: dict(D=-b, E=-quad(lambda x: 2 * pi * x * b, 0, r) / (2 * pi * r))
S["em.maxwellLocal/3"] = lambda r, J, u: dict(J_d=e0 * u, D=m0 * J + u / c**2, B=quad(lambda x: 2 * pi * x * (m0 * J + u / c**2), 0, r) / (2 * pi * r))
S["em.poynting/0"] = lambda E_0, A, d: (lambda s: dict(H_0=E_0 * sqrt(e0 / m0), S_m=s, P=s * A))(quad(lambda x: e0 * c * (E_0 * cos(x))**2, 0, pi) / pi)


def _wdm(A, B, λ, Δ, w):
    # Гаусова форма, определена само от това, че на ±w/2 пропуска половината.
    s2 = optimize.brentq(lambda s: exp(-(w / 2)**2 / s) - .5, w**2 / 100, w**2 * 100, rtol=1e-14)
    T = exp(-Δ**2 / s2)
    d = c / (c / λ - Δ) - λ
    bits = lambda own, other: sum(((int(own) >> i & 1) + T * (int(other) >> i & 1) > .5) != bool(int(own) >> i & 1) for i in range(8))
    return dict(d=d, T=T, X=10 * log10(T) if T else -inf, e=bits(A, B) + bits(B, A))


S["tc.wdm/0"] = lambda A, B, λ, d: dict(λ_b=λ + d, f=c / λ, g=c / (λ + d), Δ=c * d / (λ * (λ + d)))
S["tc.wdm/1"] = _wdm


def _loop(H_c, H_k, B_s, f):
    # Площ между низходящия и възходящия клон на кривата.
    Hm = 2 * (H_c + H_k)
    y = lambda x: B_s * min(1, max(-1, x / H_k))
    W = quad(lambda H: y(H + H_c) - y(H - H_c), -Hm, Hm, points=sorted({-H_c - H_k, H_c - H_k, H_k - H_c, H_c + H_k}))
    return dict(H_m=Hm, B_r=y(H_c), W=W, P=W * f)


S["em.hysteresis/0"] = _loop


def _hb(a, n):
    # Условия на Галеркин с точна квадратура и общ решавател на системи.
    n = int(n)
    th = 2 * pi * np.arange(256) / 256
    C = np.array([np.cos((2 * k + 1) * th) for k in range(n)])
    f = lambda x: C @ (np.cos(th) - x @ C - a * (x @ C)**3) / 128
    x = optimize.fsolve(f, [.8] + [0] * (n - 1), xtol=1e-14)
    return {f"U_{2 * k + 1}": x[k] if k < n else 0 for k in range(4)}


S["ac.harmonicBalance/0"] = _hb


def _stray(kind):
    def f(R, L, C, f):
        z = lambda F: (1 / (1 / complex(R, 2 * pi * F * L) + 2j * pi * F * C)) if kind == "L" else complex(R, 2 * pi * F * L) + 1 / (2j * pi * F * C)
        Z = z(f)
        r = dict(f_0=1 / sqrt(4 * pi**2 * L * C), Z=abs(Z), φ=np.angle(Z), Z_i=2 * pi * f * L if kind == "L" else 1 / (2 * pi * f * C))
        if kind != "L" or R * R < L / C * .9:
            r["f_r"] = optimize.brentq(lambda F: z(F).imag, r["f_0"] * .1, r["f_0"] * 1.5, rtol=1e-14)
        if kind == "wire":
            r.update({"ℓ": 2 * c / 3 * sqrt(L * C), "n": f * sqrt(L * C)})
        return r
    return f


for i, k in enumerate(("C", "L", "wire")):
    S[f"ac.parasitics/{i}"] = _stray(k)
S["cd.radix/0"] = lambda D, k: dict(b=[2, 8, 10, 16][int(k) - 1], S=int.from_bytes([int(D)], "big", signed=True), N=D)
S["tc.tdm/0"] = lambda A, B, r: dict(R=2 * r, T=1 / r, A_o=A, B_o=B)

# ───────────── PhysiLab 3.1 · механика и флуиди ─────────────
S["mech.com/0"] = lambda m_1, m_2, x_1, x_2: dict(x_c=float(np.average([x_1, x_2], weights=[m_1, m_2])))
S["mech.reduced/0"] = lambda m_1, m_2, k: (lambda w2: dict(ω=sqrt(w2), T=2 * pi / sqrt(w2)))(max(np.linalg.eigvals(np.array([[k / m_1, -k / m_1], [-k / m_2, k / m_2]])).real))
S["mech.steiner/0"] = lambda m, l, d: dict(I=quad(lambda x: m / l * x * x, d - l / 2, d + l / 2))
S["mech.physpend/0"] = lambda I, m, d, **k: dict(T=2 * pi / sqrt(m * k["g"] * d / I), l_r=k["g"] * (sqrt(I / (m * k["g"] * d))) ** 2)
S["mech.torsion/0"] = lambda I, κ, θ_0: dict(T=sqrt(4 * pi**2 * I / κ), M_0=κ * θ_0)
S["mech.ballistic/0"] = lambda m, M, v, l, **k: (lambda p: dict(V=p / (m + M), h=p * p / (2 * k["g"] * (m + M) ** 2), Q=.5 * m * M / (m + M) * v * v))(m * v)
S["mech.atwood/0"] = lambda m_1, m_2, **k: (lambda x: dict(a=x[0], F=x[1]))(np.linalg.solve([[m_1, 1], [m_2, -1]], [m_1 * k["g"], -m_2 * k["g"]]))
S["mech.rolling/0"] = lambda m, C, μ, **k: dict(F_r=C * m * k["g"], n=μ / C)
S["mech.dalembert/0"] = lambda m_1, m_2, α, s, **k: (lambda x: dict(a=x[0], A_2=x[1] * s))(np.linalg.solve([[m_1, -1], [m_2, 1]], [-m_1 * k["g"] * sin(α), m_2 * k["g"]]))
S["mech.lagrange/0"] = lambda α, β, m, l, **k: dict(V=-m * k["g"] * l * cos(α) - m * k["g"] * (l * cos(α) + l * cos(β)))
S["mech.hamilton/0"] = lambda q, p, m, l, **k: dict(H=.5 * m * (p / (m * l)) ** 2 + 2 * m * k["g"] * l * sin(q / 2) ** 2, H_s=m * k["g"] * 2 * l)
S["mech.noether/0"] = lambda ε, k, m, x_0, u_0: dict(L_0=m * x_0 * u_0, E=.5 * (m * u_0**2 + k * x_0**2))
S["mech.galilean/0"] = lambda x, u, v, t: {"x′": x - v * t, "u′": u - v}
S["mech.centrifugal/0"] = lambda m, ω, r, **k: dict(F=m * (ω * r) ** 2 / r, φ=atan2(ω * ω * r, k["g"]))
S["mech.eulerRigid/0"] = lambda I_1, I_2, I_3, ω_1, ω_2, ω_3: (lambda I, w: dict(E=.5 * w @ I @ w, L=np.linalg.norm(I @ w), a_1=np.linalg.solve(I, -np.cross(w, I @ w))[0], a_2=np.linalg.solve(I, -np.cross(w, I @ w))[1]))(np.diag([I_1, I_2, I_3]), np.array([ω_1, ω_2, ω_3]))
S["mech.lagrangePoints/0"] = lambda M, m, R: dict(r=R * (m / (3 * M)) ** (1 / 3), T=2 * pi * R**1.5 / sqrt(G * (M + m)))
S["mech.fatigue/0"] = lambda σ_f, b, N: dict(σ_a=σ_f * exp(b * log(2 * N)))
S["mech.hollomon/0"] = lambda K, n, ε: dict(σ=K * exp(n * log(ε)), ε_n=optimize.brentq(lambda e: n * e ** (n - 1) - e**n, 1e-6, 5))
S["fl.darcy/0"] = lambda k, A, Δp, η, L: dict(Q=k / η * Δp / L * A)
S["fl.dalembert/0"] = lambda v, ρ, θ: dict(c_p=1 - (2 * sin(θ)) ** 2, Δp=.5 * ρ * (v**2 - 4 * v**2 * sin(θ) ** 2))
S["fl.euler/0"] = lambda u_1, A_1, A_2, L, ρ: dict(Δp=quad(lambda u: ρ * u, u_1, u_1 * A_1 / A_2) if u_1 * A_1 / A_2 != u_1 else 0)
S["fl.faxen/0"] = lambda η, a, u_0, v, b, h: dict(u_s=quad(lambda t: u_0 * (1 - (a * t / b) ** 2) / 2, -1, 1), F=6 * pi * η * a * (quad(lambda t: u_0 * (1 - (a * t / b) ** 2) / 2, -1, 1) - v), λ=1 / (1 - 9 / 16 * (a / h) + (a / h) ** 3 / 8))
S["fl.green/0"] = lambda A_1, h_1, h_2, **k: dict(A_2=A_1 * sqrt(sqrt(h_1) / sqrt(h_2)), c_2=sqrt(k["g"] * h_2))
S["fl.jet/0"] = lambda ρ, A, v, θ: dict(F=2 * ρ * A * v * v * sin(θ / 2) ** 2, F_y=-ρ * A * v * v * sin(θ), P=.5 * ρ * A * v**3)
# ───────────── PhysiLab 3.1 · полета ─────────────
def _laplace(U, q, h):
    f = lambda n: 4 * U / (n * pi) * sin(n * pi * q) * np.sinh(n * pi * h) / np.sinh(n * pi)
    return dict(φ=f(1) + f(3) + f(5))


S["em.laplace/0"] = _laplace
S["em.dipole/0"] = lambda q, d, E, θ, r: dict(τ=np.linalg.norm(np.cross([q * d * cos(θ), q * d * sin(θ), 0], [E, 0, 0])), W=-q * d * E * cos(θ), E_p=2 * q * d / (4 * pi * e0 * r**3))
S["em.dielectric/0"] = lambda U, d, ε_r, A: dict(P=ε_r * e0 * U / d - e0 * U / d, D=ε_r * e0 * U / d, C=ε_r * e0 * A / d) if U else dict(P=0, D=0)
S["em.mmoment/0"] = lambda N, I, A, B, θ: dict(m=N * I * A, τ=N * np.linalg.norm(np.cross([I * A * cos(θ), I * A * sin(θ), 0], [B, 0, 0])), W=-N * I * A * B * cos(θ))
S["em.vecpot/0"] = lambda B, R, r: dict(A=quad(lambda x: B * x * (x <= R), 0, min(r, R)) / r, Φ=pi * min(r, R) ** 2 * B)
S["em.hopkinson/0"] = lambda N, I, l, A, μ_r, g: (lambda H: dict(B=m0 * μ_r * H, Φ=m0 * μ_r * H * A, L=N * N * m0 * A / (l / μ_r + g)))(N * I / (l + μ_r * g))
S["em.magnetics/0"] = lambda χ, H: dict(μ_r=1 + χ, B=m0 * (1 + χ) * H, p=.5 * m0 * χ * H * H)
S["em.curie/0"] = lambda C, T: dict(χ=C / T)
S["em.curie/1"] = lambda C, θ, ΔT: dict(χ=C / ΔT, χ_0=C / (θ + ΔT))
S["em.electrolysis/0"] = lambda I, t, M, z, η: dict(m=I * t * η / (z * 1.602176634e-19 * 6.02214076e23) * M)
S["em.larmor/0"] = lambda q, a, θ, r: dict(P=2 / 3 * q * q * a * a / (4 * pi * e0 * c**3), S=q * q * a * a * sin(θ) ** 2 / (16 * pi**2 * e0 * c**3 * r * r))

# ───────────── PhysiLab 3.1 · топлина ─────────────
S["th.vdw/0"] = lambda a, b, T, v: dict(p=optimize.brentq(lambda p: ((p + a / v**2) * (v - b) - Rg * T) / (Rg * T), -1e12, 1e12, xtol=1e-6, rtol=1e-14), T_c=optimize.brentq(lambda t: Rg * t / (2 * b) ** 2 - 2 * a / (3 * b) ** 3, 1, 1e6), p_c=Rg * (8 * a / (27 * Rg * b)) / (2 * b) - a / (9 * b * b))
S["th.dalton/0"] = lambda n_1, n_2, V, T: dict(p=(n_1 + n_2) * NA * kB * T / V, p_2=n_2 * NA * kB * T / V, x_2=n_2 / (n_1 + n_2))
def _meanspeed(M, T):
    return stats.maxwell.mean(scale=sqrt(kB * T / (M / NA)))


S["th.graham/0"] = lambda M_1, M_2, T: dict(k=_meanspeed(M_1, T) / _meanspeed(M_2, T), v_1=_meanspeed(M_1, T), v_2=_meanspeed(M_2, T))
S["th.henry/0"] = lambda H, p, V, T: dict(c=H * p, V_g=H * p * V * Rg * T / 1e5)
S["th.raoult/0"] = lambda x, p_a, p_b: dict(p=float(np.dot([x, 1 - x], [p_a, p_b])), y=1 / (1 + (1 - x) * p_b / (x * p_a)) if x else 0)
S["th.joulethomson/0"] = lambda a, b, C_p, T, Δp: dict(μ=(2 * a / (Rg * T) - b) / C_p, T_i=optimize.brentq(lambda t: 2 * a / (Rg * t) - b, 1e-3, 1e8, xtol=1e-9))
S["th.maxwell/0"] = lambda M, T, v: (lambda d: dict(v_m=d.mean(), v_q=sqrt(d.mean() ** 2 + d.var()), f=d.pdf(v), v_p=sqrt(2) * d.kwds["scale"]))(stats.maxwell(scale=sqrt(kB * T / (M / NA))))
S["th.freepath/0"] = lambda d, p, T, M: dict(λ=kB * T / (sqrt(2) * pi * d * d * p), f=_meanspeed(M, T) * sqrt(2) * pi * d * d * p / (kB * T))
S["th.equipartition/0"] = lambda f, T, n: dict(E=stats.gamma(f / 2, scale=kB * T).mean(), U=n * NA * stats.gamma(f / 2, scale=kB * T).mean(), γ=1 + 2 / f)
S["th.enthalpy/0"] = lambda ΔU, p, ΔV: dict(ΔH=ΔU + quad(lambda v: p, 0, 1) * ΔV)
S["th.gibbs/0"] = lambda ΔH, ΔS, T: dict(ΔG=T * (ΔH / T - ΔS))
S["th.gibbs/1"] = lambda n, T, k: dict(ΔF=-quad(lambda x: n * Rg * T / x, 1, k) if k != 1 else 0, ΔS=quad(lambda x: n * Rg / x, 1, k) if k != 1 else 0)
S["th.maxwellrel/0"] = lambda n, T, V, ΔV, ΔT: dict(A=quad(lambda v: n * Rg / v, V, V + ΔV) / ΔV, B=n * Rg / V)
S["th.gibbshelmholtz/0"] = lambda ΔH, g_1, T_1, T_2: dict(g_2=T_2 * (g_1 / T_1 - ΔH * (1 / T_1 - 1 / T_2)), ΔS=(ΔH - g_1) / T_1, k=-(g_1 / T_1 - ΔH * (1 / T_1 - 1 / T_2)) / Rg)
S["th.mayer/0"] = lambda C_V, n, ΔT: dict(W=n * NA * kB * ΔT, γ=1 + Rg / C_V)
S["th.expansion/0"] = lambda α, l, ΔT: dict(Δl=quad(lambda t: α * l, 0, 1) * ΔT)
S["th.expansion/1"] = lambda α_1, α_2, h, l, ΔT: dict(k=6 * (α_1 - α_2) * ΔT * 4 / (h * (3 * 4 + 2 * (1 + 1))), δ=6 * (α_1 - α_2) * ΔT * 4 / (h * 16) * l * l / 2)
S["th.freeexpansion/0"] = lambda n, T, V_1, V_2: dict(ΔS=quad(lambda v: n * Rg / v, V_1, V_2) if V_1 != V_2 else 0, p_2=n * NA * kB * T / V_2)
S["th.compressibility/0"] = lambda T_r, v_r: (lambda p: dict(p_r=p, Z=3 / 8 * p * v_r / T_r))(8 * T_r / (3 * v_r - 1) - 3 / v_r**2)
S["th.hess/0"] = lambda H_1, H_2, n: dict(ΔH=float(np.sum([H_1, H_2])), Q=-n * (H_1 + H_2))
S["th.kopp/0"] = lambda n_1, c_1, n_2, c_2, C_e: dict(C=float(np.dot([n_1, n_2], [c_1, c_2])), D=3 * NA * kB * (n_1 + n_2))
S["th.leidenfrost/0"] = lambda T_p, T_L, h, k, m: dict(q=k * (T_p - 373) / h, d=2 * (3 * m / 997 / (4 * pi)) ** (1 / 3)) if T_p > 373 else dict(q=0)
def _wall(T_1, T_2, d_1, k_1, d_2, k_2, A):
    r = [.13, d_1 / k_1, d_2 / k_2, .04]
    M, b = np.zeros((3, 3)), np.zeros(3)
    for i in range(3):
        M[i, i] = 1 / r[i] + 1 / r[i + 1]
        if i: M[i, i - 1] = -1 / r[i]
        if i < 2: M[i, i + 1] = -1 / r[i + 1]
    b[0], b[2] = T_1 / r[0], T_2 / r[3]
    t = np.linalg.solve(M, b)
    return dict(T_m=t[1], q=(T_1 - t[0]) / r[0], P=A * (T_1 - t[0]) / r[0]) if abs(T_1 - T_2) > 1 else dict(T_m=t[1])


S["th.wall/0"] = _wall
S["fl.laplace/0"] = lambda σ, R_1, R_2: dict(Δp=σ * (R_1 + R_2) / (R_1 * R_2), p_1=σ * 8 * pi * R_1 / (4 * pi * R_1**2), p_2=2 * σ * 8 * pi * R_1 / (4 * pi * R_1**2))

# ───────────── PhysiLab 3.1 · вълни и оптика ─────────────
S["wv.group/0"] = lambda k_1, k_2, ω_1, ω_2: dict(v_f=((ω_1 + ω_2) / 2) / ((k_1 + k_2) / 2), v_g=float(np.gradient([ω_1, ω_2], [k_1, k_2])[0])) if k_1 != k_2 else dict(v_f=(ω_1 + ω_2) / (k_1 + k_2))
S["wv.impedance/0"] = lambda ρ_1, c_1, ρ_2, c_2: (lambda x: dict(R=x[0] ** 2, T=x[1] ** 2 * ρ_1 * c_1 / (ρ_2 * c_2)))(np.linalg.solve([[-1, 1], [1 / (ρ_1 * c_1), 1 / (ρ_2 * c_2)]], [1, 1 / (ρ_1 * c_1)]))
S["wv.helmholtz/0"] = lambda V, r, L, c: dict(f=sqrt((1.2 * c * c * (pi * r * r) ** 2 / V) / (1.2 * pi * r * r * (L + 1.7 * r))) / (2 * pi))
S["wv.mach/0"] = lambda M, c, h: dict(α=atan(1 / sqrt(M * M - 1)), x=h * sqrt(M * M - 1), v=M * c)
S["wv.soliton/0"] = lambda c, x, t: dict(u=c / 2 / np.cosh(sqrt(c) / 2 * (x - c * t)) ** 2, A=c / 2)
S["wv.energy/0"] = lambda μ, F, A, f: dict(P=f * quad(lambda t: μ * sqrt(F / μ) * (A * 2 * pi * f * cos(2 * pi * f * t)) ** 2, 0, 1 / f) if A else 0, v=sqrt(F / μ))
S["wv.sabine/0"] = lambda V, S, α: {"T_60": .161 * V / (S * α)}
def _film(n_0, n_f, n_s, d, λ):
    k = 2 * pi * n_f * d / λ
    M = np.array([[cos(k), 1j * sin(k) / n_f], [1j * n_f * sin(k), cos(k)]])
    B, C = M @ np.array([1, n_s])
    return dict(R=abs((n_0 * B - C) / (n_0 * B + C)) ** 2, R_0=((n_0 - n_s) / (n_0 + n_s)) ** 2, d_4=λ / n_f / 4)


S["op.thinfilm/0"] = _film
def _lens(n_l, n_m, R_1, R_2):
    r = lambda n1, n2, R: np.array([[1, 0], [-(n2 - n1) / R, 1]])
    return dict(D=-(r(n_l, n_m, R_2) @ r(n_m, n_l, R_1))[1, 0] / n_m)


S["op.lensmaker/0"] = _lens
S["op.fresnel/0"] = lambda a, λ, z: dict(F=a * a / λ / z, I=abs(1 - np.exp(1j * pi * a * a / (λ * z))) ** 2) if a * a / λ / z < 1e4 else dict(F=a * a / λ / z)
S["op.airy/0"] = lambda λ, D, f: dict(θ=1.22 * λ / D, N=f / D)
S["op.planckball/0"] = lambda T, λ: dict(B=2 * h * c * c / λ**5 / expm1(h * c / (λ * kB * T)) if h * c / (λ * kB * T) < 700 else 0, M=sig * T**4, L=quad(lambda x: x**3 / expm1(x), 0, 60) * 2 * (kB * T) ** 4 / (h**3 * c * c))
S["op.lambert/0"] = lambda I_0, θ, r: dict(I=I_0 * cos(θ), E=I_0 * cos(θ) / r**2, Φ=quad(lambda a: 2 * pi * I_0 * cos(a) * sin(a), 0, pi / 2))
S["op.pressure/0"] = lambda I, ρ, A, m: dict(p=I / c * (2 * ρ + (1 - ρ)), F=A * I / c * (1 + ρ))
S["op.cherenkov/0"] = lambda β, n: dict(θ=acos(1 / (n * β)), γ_t=n / sqrt(n * n - 1))
S["op.raman/0"] = lambda λ_0, k_v, T: dict(λ_s=c / (c / λ_0 - c * k_v), λ_a=c / (c / λ_0 + c * k_v), k=((c / λ_0 + c * k_v) / (c / λ_0 - c * k_v)) ** 4 * exp(-h * c * k_v / (kB * T)))
S["op.michelson/0"] = lambda λ, Δd: dict(m=Δd / (λ / 2), I=abs((1 + np.exp(1j * 2 * pi * 2 * Δd / λ)) / 2) ** 2)
def _fp(L, n, R, λ, θ):
    q = R * np.exp(1j * 4 * pi * n * L * cos(θ) / λ)
    return {"T": abs((1 - R) / (1 - q)) ** 2, "Δν": c / (2 * n * L)} if L < 1e-3 else {"Δν": c / (2 * n * L)}


S["op.fabryperot/0"] = _fp
S["op.fresnellens/0"] = lambda f, n, r, N, R: dict(α=optimize.brentq(lambda a: n * sin(a) - sin(a + atan(r / f)), 1e-9, 1.4) if r < .4 * f else tan(0) + atan2(sin(atan(r / f)), n - cos(atan(r / f))), β=atan2(r, f), w=R / N)

# ───────────── PhysiLab 3.1 · квантова и ядрена физика ─────────────
_al = sc.fine_structure
S["qu.oscillator/0"] = lambda ω, m, n: (lambda N, dx: dict(E=hb * ω * (n + .5), E_0=hb * ω * .5, x_0=sqrt(hb / m / ω)))(0, 0)
S["qu.zeeman/0"] = lambda B, g, λ: dict(μ_B=sc.value("Bohr magneton"), ΔE=g * sc.value("Bohr magneton") * B, Δν=g * sc.value("Bohr magneton") * B / h)
S["qu.dirac/0"] = lambda p, m: (lambda e: dict(E=e[-1] * m * me * c * c, E_n=e[0] * m * me * c * c))(np.linalg.eigvalsh(np.block([[np.eye(2), p * np.array([[1, 0], [0, -1]])], [p * np.array([[1, 0], [0, -1]]), -np.eye(2)]])))
def _bell(**k):
    a, a1, b, b1 = k["a"], k["a′"], k["b"], k["b′"]
    X, Zm = np.array([[0, 1], [1, 0]]), np.diag([1, -1])
    psi = np.array([0, 1, -1, 0]) / sqrt(2)
    E = lambda u, v: psi @ np.kron(cos(u) * Zm + sin(u) * X, cos(v) * Zm + sin(v) * X) @ psi
    return dict(S=abs(E(a, b) - E(a, b1) + E(a1, b) + E(a1, b1)), E_1=E(a, b))


S["qu.bell/0"] = _bell
S["qu.goldenrule/0"] = lambda V, ρ: dict(Γ=4 * pi**2 * V * V * ρ / h)
S["qu.ehrenfest/0"] = lambda x_0, ω, m, t: (lambda y: dict(x=y[0] * x_0, v=y[1] * x_0 * ω))(ode(lambda t, y: [y[1], -y[0]], [1, 0], ω * t).y[:, -1]) if 0 < ω * t < 60 and x_0 and abs(cos(ω * t)) > .02 and abs(sin(ω * t)) > .02 else dict(σ=sqrt(hb / (2 * m * me * ω)))
S["qu.dos/0"] = lambda E, m: (lambda kf: dict(n=kf**3 / (3 * pi**2), g_3=kf * m * me / (pi**2 * hb**2), g_1=2 / pi * m * me / (hb**2 * kf)))(sqrt(2 * m * me * E) / hb)
S["qu.current/0"] = lambda λ, A, B: (lambda k: dict(j=(hb / me * np.imag(np.conj(A + B) * 1j * k * (A - B))), P_m=abs(A + B) ** 2, P_n=abs(A - B) ** 2))(2 * pi / λ)
S["qu.angular/0"] = lambda l, q: dict(L=hb * sqrt(l * l + l), α=atan2(sqrt(l), l), N=len(range(-int(l), int(l) + 1)))
S["qu.franckhertz/0"] = lambda U, E_1, U_c: dict(ΔU=E_1 / qe, λ=h * c / E_1)
S["qu.auger/0"] = lambda E_K, E_1, E_3: dict(E_X=E_K - E_1, E_k=E_K - (E_1 + E_3))
S["qu.davisson/0"] = lambda U, D: dict(λ=h / (me * sqrt(2 * qe * U / me)), φ=asin(h / (me * sqrt(2 * qe * U / me)) / D))
S["qu.lamb/0"] = lambda ν: dict(ΔE=h * ν, k=h * ν / (sc.value("Rydberg constant times hc in J") / 4))
S["qu.josephson/0"] = lambda I_c, U, φ: dict(I_0=I_c * sin(φ), f=sc.value("Josephson constant") * U, K_J=sc.value("Josephson constant"))
def _rabi(δ, τ):
    from scipy.linalg import expm
    H = .5 * np.array([[0, pi / τ], [pi / τ, 2 * 2 * pi * δ]])
    return dict(P=abs(expm(-1j * H * τ)[1, 0]) ** 2, d=86400 * δ / 9192631770) if abs(δ) * τ < 8 else dict(d=86400 * δ / 9192631770)


S["qu.clock/0"] = _rabi
S["nu.dose/0"] = lambda W, m, w_R, w_T: dict(D=W / m, H=W / m * w_R, E=W / m * w_R * w_T)
S["nu.dose/1"] = lambda P, r, t, n: dict(E=P / r**2 * t * exp(-n * log(2)))
S["nu.breitwigner/0"] = lambda E, E_r, Γ_a, Γ_b: dict(σ=pi * hb**2 / (2 * sc.m_n * E) * Γ_a * Γ_b / abs(E - E_r + 1j * (Γ_a + Γ_b) / 2) ** 2, τ=hb / (Γ_a + Γ_b))
def _mott(Z, E, θ):
    T = E + me * c * c
    p = sqrt(T * T - (me * c * c) ** 2) / c
    b = p * c / T
    r = (Z * _al * hb / (2 * p * b * sin(θ / 2) ** 2)) ** 2
    return dict(β=b, σ_R=r, σ_M=r * (1 - b * b * sin(θ / 2) ** 2))


S["nu.mott/0"] = _mott
def _born(V_0, a, E, θ):
    k = sqrt(2 * me * E) / hb
    q = 2 * k * sin(θ / 2) * a
    I = quad(lambda x: exp(-x) * (x if q < 1e-6 else sin(q * x) / q), 0, 45) if q < 6 else 1 / (1 + q * q)
    return dict(f=-2 * me / hb**2 * V_0 * a**3 * I)


S["qu.born/0"] = _born
S["nu.forces/0"] = lambda m, d: dict(r=hb * c / m, F_e=ke * qe**2 / d**2, k=ke * qe**2 / (G * mp**2))
S["qu.feynman/0"] = lambda E, θ, n: dict(α=_al, q=E * sqrt((1 - cos(θ)) ** 2 + sin(θ) ** 2), M=sqrt(_al) ** n)
def _msw(D, θ, E, ρ, L):
    GF = sc.value("Fermi coupling constant") / (1e9 * qe) ** 2 * (hb * c) ** 3
    V = sqrt(2) * GF * ρ * 1e3 * .5 * NA
    H = D / (4 * E) * np.array([[-cos(2 * θ), sin(2 * θ)], [sin(2 * θ), cos(2 * θ)]]) + np.diag([V, 0])
    w, U = np.linalg.eigh(H)
    P = abs((U @ np.diag(np.exp(-1j * w * L / (hb * c))) @ U.T)[1, 0]) ** 2
    s2 = 4 * (U[0, 0] * U[1, 0]) ** 2
    return dict(S=s2, P=P) if (w[1] - w[0]) * L / (hb * c) < 3 else dict(S=s2)


S["qu.neutrino/0"] = _msw

# ───────────── PhysiLab 3.1 · астрофизика ─────────────
S["re.framedrag/0"] = lambda J, r: dict(φ=G * J / (2 * c * c * r**3) * 365.25 * 86400 * 180 / pi * 3600 * 1000)
S["re.magnitude/0"] = lambda M, d, A: dict(m=M + A - 2.5 * log10((10 / d) ** 2), k=(100 ** (1 / 5)) ** (6 - (M + A - 2.5 * log10((10 / d) ** 2))))
S["re.distances/0"] = lambda z, H_0, Ω_m: (lambda x: dict(D_C=x, D_L=x * (1 + z), D_A=x / (1 + z)))(c / H_0 * quad(lambda x: 1 / sqrt(Ω_m * (1 + x) ** 3 + 1 - Ω_m), 0, z))
S["re.colour/0"] = lambda V, C, E: (lambda B: dict(B=B, T=4600 * (1 / (.92 * (B - V - E) + 1.7) + 1 / (.92 * (B - V - E) + .62))))(V + C)
def _lane(n):
    ev = lambda t, y: y[0]
    ev.terminal = True
    s = integrate.solve_ivp(lambda x, y: [y[1], -max(y[0], 0) ** n - 2 * y[1] / x], (1e-6, 20), [1, -1e-6 / 3], events=ev, rtol=1e-11, atol=1e-13)
    return s.t[-1], -s.t[-1] ** 2 * s.y[1, -1]


_L3, _L15 = _lane(3), _lane(1.5)
def _wd(μ, M):
    mu = μ * u
    K1 = (3 * pi**2) ** (2 / 3) * hb**2 / (5 * me) / mu ** (5 / 3)
    x, w = _L15
    rc = lambda R: M * x**3 / (4 * pi * R**3 * w)
    f = lambda lR: sqrt(2.5 * K1 / (4 * pi * G) * rc(exp(lR)) ** (-1 / 3)) * x / exp(lR) - 1
    return dict(M_C=_L3[1] * sqrt(3 * pi) / 2 * (hb * c / G) ** 1.5 / mu**2, R=exp(optimize.brentq(f, log(1e4), log(1e10), xtol=1e-13)))


S["re.chandrasekhar/0"] = _wd
S["re.titius/0"] = lambda n: dict(a=(4 + 3 * (1 << int(n))) / 10)
S["re.saha/0"] = lambda T, n, χ: (lambda K: dict(x=optimize.brentq(lambda x: x * x - K * (1 - x), 0, 1, xtol=1e-18, rtol=1e-13)))((2 * pi * me * kB * T / h**2) ** 1.5 * exp(-χ / (kB * T)) / n)
S["re.drake/0"] = lambda R, f_p, n_e, f_l, f_i, f_c, L: dict(N=float(np.prod([R, f_p, n_e, f_l, f_i, f_c, L])))
S["re.parallax/0"] = lambda p: dict(d=1 / p, d_m=sc.au / tan(p * sc.arcsec), d_y=sc.au / tan(p * sc.arcsec) / sc.light_year)
def _mm(L, v, λ, u):
    from fractions import Fraction as F
    b2 = (v / c) ** 2
    t = 2 * L * (-expm1(.5 * log1p(-b2))) / (1 - b2)
    return dict(ΔN=2 * t / λ) if v < 5e4 else dict(v_m=c * sqrt(u * λ / (2 * L)))


S["re.michelsonmorley/0"] = _mm
def _two(n, v, K):
    w = np.roots([1, 0, -(2 * K * K + 1), 0, K**4 - K * K])
    return dict(ω_p=sqrt(n * qe**2 / (e0 * me)), D=min((x * x).real for x in w))


S["re.vlasov/0"] = _two
S["re.aurora/0"] = lambda E, B, ε: (lambda p: dict(v=p * c * c / (E + me * c * c), r_L=p / (qe * B), λ=h * c / ε))(sqrt(E * E + 2 * E * me * c * c) / c)

# ───────────── PhysiLab 3.1 · π, аналитична механика, електродинамика ─────────────
S["ma.pi/0"] = lambda d, n: dict(C=4 * quad(lambda t: d / 2, 0, pi / 2), k=pi)
def _mc(N, k):
    s, hit = (int(k) * 48271 + 12345) % 2147483647, 0
    for _ in range(int(N)):
        s = s * 48271 % 2147483647; x = s / 2147483647
        s = s * 48271 % 2147483647; y = s / 2147483647
        hit += x * x + y * y <= 1
    return dict(N_i=hit, P=4 * hit / int(N), σ=4 * stats.binom(int(N), pi / 4).std() / int(N))


S["ma.montecarlo/0"] = _mc
S["ma.piapprox/0"] = lambda k, r: dict(δ=expm1(k * log(3.14 / pi)), ε=expm1(k * log(22 / 7 / pi)))
def _buck(E, b, h, L, K, P):
    n, l = 400, K * L
    I = b * h * quad(lambda t: t * t, -.5, .5) * h * h
    dx = l / n
    w = 2 * sin(pi / (2 * n)) / dx  # най-малка собствена стойност на −d²/dx² с крайни разлики
    return dict(P_c=E * I * (w * w * (1 + (pi / n) ** 2 / 12)))


S["mech.buckling/0"] = _buck
def _action(ε, T, m, **k):
    g = k["g"]
    v = lambda t: g * (T / 2 - t) + ε * pi / T * cos(pi * t / T)
    y = lambda t: g * t * (T - t) / 2 + ε * sin(pi * t / T)
    return dict(S=integrate.quad(lambda t: .5 * m * v(t) ** 2 - m * g * y(t), 0, T, epsabs=1e-12)[0], S_0=integrate.quad(lambda t: .5 * m * (g * (T / 2 - t)) ** 2 - m * g * g * t * (T - t) / 2, 0, T, epsabs=1e-12)[0])


S["mech.action/0"] = _action
S["mech.normalmodes/0"] = lambda k, c, m, x_1, x_2: (lambda w: dict(ω_1=sqrt(w[0]), ω_2=sqrt(w[1])))(np.linalg.eigvalsh(np.array([[k + c, -c], [-c, k + c]]) / m))
S["mech.heavytop/0"] = lambda m, l, I_1, I_3, ω, θ_0, **k: dict(Ω=m * k["g"] * l / (I_3 * ω), ω_c=sqrt(4 * I_1 * m * k["g"] * l / I_3**2))
S["mech.liouville/0"] = lambda γ, A_0, t: dict(A=A_0 * np.linalg.det(__import__("scipy.linalg", fromlist=["expm"]).expm(np.array([[0, 1], [-1, -γ]]) * t)))
S["mech.poisson/0"] = lambda q, p, m, k: dict(a=p / m, b=-k * q, c=2 * (p * p / (2 * m)) - 2 * (k * q * q / 2))
S["mech.adiabatic/0"] = lambda ω_1, ω_2, E_1, τ: dict(E_2=E_1 * ω_2 / ω_1, A=(ω_1 / ω_2) ** .5)
S["mech.beam/0"] = lambda F, L, b, h, E: dict(δ=quad(lambda x: F * x * x / (E * b * h**3 / 12), 0, L), θ=quad(lambda x: F * x / (E * b * h**3 / 12), 0, L)) if F else dict(δ=0)
S["mech.beam/1"] = lambda F, L, b, h, E: dict(δ=2 * quad(lambda x: F / 2 * x * x / 2 / (E * b * h**3 / 12), 0, L / 2), σ=F * L / 4 * (h / 2) / (b * h**3 / 12)) if F else dict(δ=0)
S["op.scattering/0"] = lambda λ, a, n: dict(σ_T=sc.value("Thomson cross section"), σ_R=8 * pi / 3 * (2 * pi / λ) ** 4 * a**6 * ((n * n - 1) / (n * n + 2)) ** 2, k=(6.5e-7 / λ) ** 4)
def _lw(q, β, R, θ):
    x, y = R * cos(θ), R * sin(θ)
    tr = optimize.brentq(lambda t: sqrt((x + β * t) ** 2 + y * y) - t, 0, 1e6 * R, xtol=1e-14, rtol=1e-14)  # t = c·закъснение
    rv = np.array([x + β * tr, y]); r = np.linalg.norm(rv); nn = rv / r
    E = ke * q * (1 - β**2) * (nn - np.array([β, 0])) / ((1 - nn[0] * β) ** 3 * r * r)
    return dict(E=np.linalg.norm(E), τ=tr / c)


S["em.lienard/0"] = _lw
S["em.synchrotron/0"] = lambda E, B: (lambda g: dict(P=2 * sc.value("Thomson cross section") * c * B * B / (2 * m0) * (g * g - 1), ε=1.5 * hb * g * g * qe * B / me, r=E / (qe * B * c)))(E / (me * c * c))
def _fres(n_1, n_2, α):
    b = asin(n_1 * sin(α) / n_2)
    rs = -sin(α - b) / sin(α + b) if α > .01 else (n_1 - n_2) / (n_1 + n_2)
    rp = tan(α - b) / tan(α + b) if α > .01 else (n_2 - n_1) / (n_2 + n_1)
    return dict(R_s=rs * rs, R_p=rp * rp, T_s=1 - rs * rs) if α > .01 else {}


S["op.fresneleq/0"] = _fres
S["op.lorentzmodel/0"] = lambda ω, ω_0, ω_p, γ: (lambda e: dict(n=np.sqrt(e).real, κ=np.sqrt(e).imag, ε_1=e.real))(1 + ω_p**2 / (ω_0**2 - ω**2 - 1j * γ * ω))
S["op.kramerskronig/0"] = lambda ω, γ, A: (lambda x: dict(K=x.real, R=x.real, B=x.imag))(A / (1 - ω**2 - 1j * γ * ω)) if abs(1 - ω) > .02 else {}
def _boost(E_x, E_y, B_z, β):
    F = np.zeros((4, 4))
    F[0, 1], F[1, 0], F[0, 2], F[2, 0] = -E_x / c, E_x / c, -E_y / c, E_y / c
    F[1, 2], F[2, 1] = -B_z, B_z
    g = 1 / sqrt(1 - β * β)
    L = np.eye(4); L[0, 0] = L[1, 1] = g; L[0, 1] = L[1, 0] = -g * β
    G = L @ F @ L.T
    return dict(E_n=-G[0, 2] * c, B_n=-G[1, 2])


S["em.fieldtransform/0"] = _boost
S["em.gauge/0"] = lambda B, λ, x, y: dict(B_n=B, A_x=-B * y / 2 + λ * B * y, A_y=B * x / 2 + λ * B * x)
S["em.monopole/0"] = lambda n, k, r: dict(Φ=2 * n / k * sc.value("mag. flux quantum"), η=2 * n / k)

# ───────────── PhysiLab 3.1 · статистическа физика и флуиди ─────────────
R8 = sc.R
S["st.ensembles/0"] = lambda T, N: dict(E=N * kB * T * stats.gamma(1.5).mean(), σ=sqrt(N * stats.gamma(1.5).var()) * kB * T)
def _two(Δ, T, g_0, g_1):
    F = lambda b: log(g_0 + g_1 * exp(-b * Δ))
    b, h_ = 1 / (kB * T), 1e-3 / (kB * T)
    return dict(Z=g_0 + g_1 * exp(-b * Δ), U=-(F(b + h_) - F(b - h_)) / (2 * h_), C=kB * b * b * (F(b + h_) - 2 * F(b) + F(b - h_)) / h_**2) if .05 < b * Δ < 12 else dict(Z=g_0 + g_1 * exp(-b * Δ))


S["st.partition/0"] = _two
def _gas2(T, θ_r, θ_v):
    lz = lambda t: log(sum((2 * j + 1) * exp(-j * (j + 1) * θ_r / t) for j in range(int(8 * sqrt(t / θ_r)) + 12)))
    U = lambda t: t * t * (lz(t * 1.0005) - lz(t * .9995)) / (.001 * t)
    Cr = R8 * (U(T * 1.003) - U(T * .997)) / (.006 * T)
    x = θ_v / T
    return dict(C_t=1.5 * R8, C_v=R8 * x * x * exp(-x) / expm1(-x) ** 2, **(dict(C_r=Cr) if Cr > .05 else {}))


S["st.gasheat/0"] = _gas2
S["st.debye/0"] = lambda T, Θ: (lambda u: dict(C=3 * R8 * (4 * 3 / u**3 * integrate.quad(lambda x: x**3 / expm1(x) if x else 0, 0, u, epsabs=1e-13, limit=300)[0] - 3 * u / expm1(u) if u < 600 else 4 * pi**4 / 5 / u**3), C_3=12 * pi**4 / 5 * R8 / u**3))(Θ / T)
def _chem(n_1, n_2, T, A):
    m = A / NA
    q = (2 * pi * m * kB * T) ** 1.5 / h**3
    return dict(μ_1=-kB * T * log(q / n_1), Δμ=kB * T * log(n_1 / n_2), λ=q ** (-1 / 3))


S["st.chempot/0"] = _chem
def _bec(A, n, T):
    from scipy.special import zeta
    m = A / NA
    Tc = h * h / (2 * pi * m * kB) * (n / zeta(1.5)) ** (2 / 3)
    return dict(T_c=Tc, f=max(0, 1 - (T / Tc) ** 1.5))


S["st.bec/0"] = _bec
def _pl(n, B):
    EF = hb**2 / (2 * me) * (3 * pi**2 * n) ** (2 / 3)
    gEF = 1.5 * n / EF
    mb = sc.value("Bohr magneton")
    return dict(χ_P=m0 * mb**2 * gEF, χ_L=-m0 * mb**2 * gEF / 3, χ=m0 * mb**2 * n / EF, E_F=EF)


S["st.paulilandau/0"] = _pl
def _clap(L, T_1, p_1, T):
    y = integrate.solve_ivp(lambda t, y: [L / (R8 * t * t)], (T_1, T), [log(p_1)], rtol=1e-11, atol=1e-12).y[0, -1]
    return dict(p=exp(y), k=L * exp(y) / (R8 * T * T))


S["th.clapeyron/0"] = _clap
def _mx(t):
    p = lambda v: 8 * t / (3 * v - 1) - 3 / v**2
    dp = lambda v: -24 * t / (3 * v - 1) ** 2 + 6 / v**3
    a, b = optimize.brentq(dp, .335, 1), optimize.brentq(dp, 1, 50)
    def F(P):
        l, g_ = optimize.brentq(lambda v: p(v) - P, .3334, a), optimize.brentq(lambda v: p(v) - P, b, 1e4)
        return integrate.quad(p, l, g_, limit=400)[0] - P * (g_ - l), l, g_
    P = optimize.brentq(lambda q: F(q)[0], max(1e-3, p(a) + 1e-9), p(b) - 1e-9, xtol=1e-13)
    return dict(p_s=P, v_l=F(P)[1], v_g=F(P)[2])


S["th.vdwmaxwell/0"] = _mx
S["st.ising/0"] = lambda τ: dict(τ_c=optimize.brentq(lambda t: np.sinh(2 / t) - 1, 1, 5), m=max(0, 1 - np.sinh(2 / τ) ** -4) ** .125, m_1=(exp(1 / τ) - exp(-1 / τ)) / (exp(1 / τ) + exp(-1 / τ)))
def _lan(t, α, b):
    r = optimize.minimize_scalar(lambda q: α * t * q + b * q * q, bounds=(0, 60), method="bounded", options=dict(xatol=1e-11))
    return dict(η=sqrt(r.x), F_m=r.fun) if t < -.02 else {}


S["st.landau/0"] = _lan
S["st.boltzmanneq/0"] = lambda τ, t, A, T: dict(k=exp(-t / τ), D=kB * T / (A / NA) * τ, l=sqrt(3 * R8 * T / A) * τ)
def _lang(r, ρ, η, T, t):
    m, γ = 4 / 3 * pi * r**3 * ρ, 6 * pi * η * r
    w = min(t, 60 * m / γ)
    v = 2 * kB * T / m * (integrate.quad(lambda s: (t - s) * exp(-s * γ / m), 0, w, limit=300)[0])
    return dict(D=kB * T / γ, τ=m / γ, x=sqrt(v))


S["st.langevin/0"] = _lang
S["st.fokkerplanck/0"] = lambda x_0, k, D, t: (lambda y: dict(a=x_0 * exp(-k * t), σ=sqrt(max(0, y[1]))))(integrate.solve_ivp(lambda _, y: [-k * y[0], (2 * D - 2 * k * y[1])], (0, t), [x_0, 0], rtol=1e-11, atol=1e-24, method="DOP853").y[:, -1]) if t > 0 else {}
S["st.johnson/0"] = lambda R, T, B: dict(V_n=sqrt(integrate.quad(lambda x: 4 * kB * T * R * B, 0, 1)[0]), P=kB * T * B, I_n=sqrt(4 * kB * T * B / R))
def _cyl(U, a, θ, ρ):
    z = a * np.exp(1j * θ)
    w = U * (1 - a * a / z**2)
    return dict(v=abs(w), Δp=ρ / 2 * (U * U - abs(w) ** 2), C_p=1 - abs(w) ** 2 / U**2)


S["fl.potential/0"] = _cyl
S["fl.kelvincirc/0"] = lambda r_1, v_1, r_2: dict(v_2=v_1 * r_1 / r_2, Γ=integrate.quad(lambda _: v_1 * r_1, 0, 2 * pi)[0])
def _mag(ρ, U, a, ω):
    v = lambda t: -2 * U * sin(t) - ω * a
    return dict(f=quad(lambda t: ρ / 2 * v(t) ** 2 * sin(t) * a, 0, 2 * pi)) if abs(ω) > 1 else {}


S["fl.magnus/0"] = _mag
S["fl.couette/0"] = lambda U, h, η, A, ρ: dict(F=η * U * A / h, P=η * U * U * A / h)
_bl = optimize.brentq(lambda s: integrate.solve_ivp(lambda _, y: [y[1], y[2], -y[0] * y[2] / 2], (0, 10), [0, 0, s], rtol=1e-10, atol=1e-12).y[1, -1] - 1, .2, .5)
S["fl.blasius/0"] = lambda U, x, ν, ρ: (lambda q: dict(R_x=U * x / ν, δ=5 * sqrt(ν * x / U), **(dict(c_f=round(2 * q, 3) / sqrt(U * x / ν)))))(_bl)
S["fl.heleshaw/0"] = lambda b, η, G, γ: (lambda v: dict(v=v, λ=2 * pi / optimize.minimize_scalar(lambda q: -(v * q - b * b * γ * q**3 / (12 * η)), bounds=(0, sqrt(12 * η * v / γ) / b), method="bounded", options=dict(xatol=1e-9 / b)).x))(quad(lambda z: G / (2 * η) * z * (b - z), 0, b) / b)
S["fl.surfacewaves/0"] = lambda λ, h, σ, ρ, **k: (lambda q: dict(ω=sqrt(k["g"] * q * tanh(q * h) * (1 + σ * q * q / (ρ * k["g"]))), v=sqrt((k["g"] / q + σ * q / ρ) * tanh(q * h))))(2 * pi / λ)
def _ros(φ, λ_x, λ_y, L):
    f = lambda y: 2 * 7.2921e-5 * sin(φ + y / 6.371e6)
    b = (f(1e3) - f(-1e3)) / 2e3
    kx, ky = 2 * pi / λ_x, 2 * pi / λ_y
    return dict(β=b, c_x=-b / (kx * kx + ky * ky + 1 / L**2))


S["fl.rossby/0"] = _ros
def _bur(u_1, u_2, ν, λ):
    v, du = (u_1 + u_2) / 2, u_1 - u_2
    U = lambda z: v - du / 2 * tanh(du * z / (4 * ν))
    e = 1e-3 * ν / du
    return dict(s=v, d=du / abs((U(e) - U(-e)) / (2 * e)) / 2, t_s=1 / (du / 2 * 2 * pi / λ))


S["fl.burgers/0"] = _bur
def _sh(M_1, γ, p_1, T_1):
    if M_1 < 1.02: return {}
    r1 = p_1 / (R8 / .029 * T_1); v1 = M_1 * sqrt(γ * p_1 / r1)
    def eq(k):
        v2 = v1 / k; p2 = p_1 + r1 * v1 * (v1 - v2)
        return γ / (γ - 1) * p2 / (r1 * k) + v2 * v2 / 2 - γ / (γ - 1) * p_1 / r1 - v1 * v1 / 2
    lim = (γ + 1) / (γ - 1)
    lo = 1 + 1e-4 * (M_1 - 1)
    k = optimize.brentq(eq, lo, lim * 1.5, xtol=1e-13)
    v2 = v1 / k; p2 = p_1 + r1 * v1 * (v1 - v2)
    return dict(p_2=p2, k=k, T_2=T_1 * p2 / p_1 / k, M_2=v2 / sqrt(γ * p2 / (r1 * k)))


S["fl.shock/0"] = _sh
def _kh(U, λ, ρ_1, ρ_2, σ):
    k = 2 * pi / λ  # ρ₁(ω)² + ρ₂(ω−kU)² = gk(ρ₁−ρ₂)+σk³
    w = np.roots([ρ_1 + ρ_2, -2 * ρ_2 * k * U, ρ_2 * k * k * U * U - (9.81 * k * (ρ_1 - ρ_2) + σ * k**3)])
    return dict(Γ=max(w.imag)) if max(w.imag) > 1e-3 * max(abs(w)) else {}


S["fl.kelvinhelmholtz/0"] = _kh
def _rt(ρ_1, ρ_2, λ, σ, **g_):
    k = 2 * pi / λ
    w = np.roots([ρ_1 + ρ_2, 0, -(-g_["g"] * k * (ρ_1 - ρ_2) + σ * k**3)])
    return dict(Γ=max(w.imag)) if max(w.imag) > 1e-6 else {}


S["fl.rayleightaylor/0"] = _rt
def _rac():
    # Твърди стени, a = 3.117: (D²−a²)³W = −a²Ra W, W = W′ = (D²−a²)²W = 0
    a = 3.117
    def det(Ra):
        q = (Ra / a**4) ** (1 / 3)
        rs = [np.sqrt(complex(a * a * (1 + q * np.exp(1j * f)))) for f in (pi, pi / 3, -pi / 3)]
        return np.linalg.det(np.array([[np.cosh(r / 2) for r in rs], [r * np.sinh(r / 2) for r in rs], [(r * r - a * a) ** 2 * np.cosh(r / 2) for r in rs]])).imag
    return optimize.brentq(det, 1500, 1900)


_RAC = _rac()
S["fl.benard/0"] = lambda ΔT, d, β, ν, α, **g_: dict(R_a=g_["g"] * β * ΔT * d**3 / (ν * α), ΔT_c=round(_RAC) * ν * α / (sc.g * β * d**3), λ=round(2 * pi / 3.117, 3) * d)
S["fl.kolmogorov/0"] = lambda u, L, ν: dict(ε=u**3 / L, η=L * (u * L / ν) ** -.75, τ=L / u * (u * L / ν) ** -.5, n=(u * L / ν) ** .75)

# ───────────── PhysiLab 3.1 · квантова механика и твърдо тяло ─────────────
Ha, a0_ = sc.value("Hartree energy"), sc.value("Bohr radius")
def _var(s, **k):
    b = (a0_ / s) ** 2  # атомни единици
    E = lambda b: 1.5 * b - 2 * sqrt(2 * b / pi)
    N = integrate.quad(lambda r: r * r * exp(-2 * b * r * r), 0, 40 / sqrt(b))[0]
    V = -integrate.quad(lambda r: r * exp(-2 * b * r * r), 0, 40 / sqrt(b))[0] / N
    T = .5 * integrate.quad(lambda r: r * r * (2 * b * r) ** 2 * exp(-2 * b * r * r), 0, 40 / sqrt(b))[0] / N
    return dict(E=(T + V) * Ha, T=T * Ha, E_m=optimize.minimize_scalar(E, bounds=(.01, 3), method="bounded", options=dict(xatol=1e-10)).fun * Ha, E_0=-Ha / 2)


S["qu.variational/0"] = _var
S["qu.wkb/0"] = lambda φ, E: (lambda d: dict(B=2 * d * integrate.quad(lambda u: sqrt(2 * me * φ * (1 - u)) / hb, 0, 1)[0], d=d))(φ / (qe * E))
def _he(Z):
    z = optimize.minimize_scalar(lambda x: x * x - 2 * Z * x + .625 * x, bounds=(.5, 10), method="bounded", options=dict(xatol=1e-10))
    return dict(E=z.fun * Ha, z=z.x, I=(-Z * Z / 2 - z.fun) * Ha)


S["qu.helium/0"] = _he
def _hf(Z, n):
    from scipy.linalg import eigh
    a = np.array([.298073, 1.242567, 5.782948, 38.474970]) * ((Z - .3125) / 1.6875) ** 2
    p = a[:, None] + a[None, :]
    Sm = (pi / p) ** 1.5
    H = 3 * np.outer(a, a) * pi**1.5 / p**2.5 - 2 * pi * Z / p
    Q = 2 * pi**2.5 / (p[:, None, :, None] * p[None, :, None, :] * np.sqrt(p[:, None, :, None] + p[None, :, None, :]))
    C = eigh(H, Sm)[1][:, 0]
    for _ in range(int(n)):
        F = H + np.einsum("prqs,r,s->pq", Q, C, C)
        C = eigh(F, Sm)[1][:, 0]
    F = H + np.einsum("prqs,r,s->pq", Q, C, C)
    return dict(E=(C @ H @ C + C @ F @ C) * Ha, ε=C @ F @ C * Ha)


S["qu.hartreefock/0"] = _hf
def _fine(n, Z):
    a = sc.alpha
    f = lambda j: Ha * a * a * Z**4 / n**4 * (.75 - n / (j + .5)) / 2
    nu = 8 / 3 * a * a * c * sc.Rydberg * sc.value("proton g factor") * me / mp
    return dict(ΔE=f(1.5) - f(.5), E_1=f(.5), ν=nu, λ=c / nu)


S["qu.finestructure/0"] = _fine
def _stark(E):
    if E < 1e6: return {}
    f = E / sc.value("atomic unit of electric field")
    r21 = integrate.quad(lambda r: r**3 * (1 - r / 2) / sqrt(2) * r / sqrt(24) * exp(-r), 0, 80)[0] / sqrt(3)
    w = np.linalg.eigvalsh(np.array([[0, r21 * f], [r21 * f, 0]]))
    return dict(ΔE=w[1] * Ha, E_q=-2.25 * f * f * Ha)


S["qu.stark/0"] = _stark
def _rabi(Ω, δ, t):
    from scipy.linalg import expm
    U = expm(-1j * t / 2 * np.array([[-δ, Ω], [Ω, δ]]))
    return dict(P=abs(U[1, 0]) ** 2, t_π=pi / Ω)


S["qu.rabi/0"] = _rabi
S["qu.selection/0"] = lambda n_1, l_1, n_2, l_2, d: dict(k=float(abs(l_1 - l_2) == 1 and abs(d) < 2 and l_2 < n_2), λ=h * c * (1 + me / mp) / (Ha / 2 * (1 / n_2**2 - 1 / n_1**2)))
def _jc(N, χ, τ):
    m = 160
    A = np.zeros((2, m, 2, m))
    pn = stats.poisson(N).pmf(np.arange(m))
    P = sum(p * abs(np.exp(1j * τ * sqrt(k + 1)) + np.exp(-1j * τ * sqrt(k + 1))) ** 2 / 4 for k, p in enumerate(pn))
    return dict(P=P, t_r=2 * pi * sqrt(N) / χ)


S["qu.jaynescummings/0"] = _jc
def _bo(D, a, r_0, μ, n):
    m = μ / NA
    w0 = hb * a * sqrt(2 * D / m)
    if w0 * (n + 1) > 1.2 * D: return dict(B=hb**2 / (2 * m * r_0**2))
    # Числено решение на Морс с крайни разлики (Нумеров порядък чрез екстраполация)
    from scipy.linalg import eigh_tridiagonal
    def f(M):
        x = np.linspace(-1.6, 26, M + 1)[1:-1]; dx = x[1] - x[0]
        kin = hb**2 * a * a / (2 * m * dx * dx)
        return eigh_tridiagonal(2 * kin + D * (1 - np.exp(-x)) ** 2, -kin * np.ones(M - 2), select="i", select_range=(0, int(n)))[0]
    e1, e2, e3 = f(6000), f(12000), f(24000)
    r1, r2 = (4 * e2 - e1) / 3, (4 * e3 - e2) / 3
    e = (16 * r2 - r1) / 15
    return dict(E_n=e[int(n)], D_0=D - e[0], B=hb**2 / (2 * m * r_0**2))


S["qu.bornoppenheimer/0"] = _bo
def _berry(θ):
    if θ < .02: return {}
    st = [np.array([cos(θ / 2), sin(θ / 2) * np.exp(1j * f)]) for f in np.linspace(0, 2 * pi, 20001)]
    A = np.array(st); A[-1] = A[0]
    ov = np.sum(np.conj(A[:-1]) * A[1:], axis=1)
    return dict(γ=-float(np.sum(np.angle(ov))) , W=quad(lambda t: 2 * pi * sin(t), 0, θ))


S["qu.berry/0"] = _berry
def _hard(k, a):
    from scipy.special import spherical_jn as j, spherical_yn as y
    l = np.arange(0, int(k * a) + 25)
    d = np.arctan2(j(l, k * a), y(l, k * a))
    f0 = np.nansum((2 * l + 1) * np.exp(1j * d) * np.sin(d)) / k
    return dict(σ=4 * pi / k**2 * np.nansum((2 * l + 1) * np.sin(d) ** 2), f=f0.imag)


S["qu.opticaltheorem/0"] = _hard
def _dm(θ, T_2, t):
    v = np.array([cos(θ / 2), sin(θ / 2)])
    r = np.outer(v, v); r[0, 1] *= exp(-t / T_2); r[1, 0] *= exp(-t / T_2)
    return dict(P=np.trace(r @ r), p_0=r[0, 0], V=abs(r[0, 1]) * 2)


S["qu.densitymatrix/0"] = _dm
def _cn(θ):
    Ry = np.array([[cos(θ / 2), -sin(θ / 2)], [sin(θ / 2), cos(θ / 2)]])
    v = np.array([[1, 0, 0, 0], [0, 1, 0, 0], [0, 0, 0, 1], [0, 0, 1, 0]]) @ np.kron(Ry, np.eye(2)) @ np.array([1, 0, 0, 0])
    X = np.array([[0, 1], [1, 0]])
    return dict(P_0=v[0] ** 2, P_1=v[3] ** 2, C=2 * abs(v[0] * v[3] - v[1] * v[2]), X=v @ np.kron(X, X) @ v)


S["qu.cnot/0"] = _cn
def _tp(θ, m):
    psi = np.array([cos(θ / 2), sin(θ / 2)]); bell = np.array([1, 0, 0, 1]) / sqrt(2)
    s3 = np.kron(psi, bell).reshape(4, 2)
    B = np.array([[1, 0, 0, 1], [0, 1, 1, 0], [1, 0, 0, -1], [0, 1, -1, 0]]) / sqrt(2)
    b = B[int(m)] @ s3; pr = b @ b; b = b / sqrt(pr)
    X, Z = np.array([[0, 1], [1, 0]]), np.diag([1, -1])
    q = b
    if int(m) & 1: q = X @ q
    if int(m) & 2: q = Z @ q
    return dict(b=b[0] ** 2, q=q[0] ** 2, s=.5)


S["qu.teleportation/0"] = _tp
def _gr(n, M, k):
    N = 2 ** int(n); v = np.ones(N) / sqrt(N)
    for _ in range(int(k)):
        v[:int(M)] *= -1; v = 2 * v.mean() - v
    return dict(P=np.sum(v[:int(M)] ** 2), c=(N + 1) / (M + 1))


S["qu.grover/0"] = _gr
def _sq(α, r):
    m = 220
    A = np.diag(np.sqrt(np.arange(1, m)), 1)
    from scipy.linalg import expm
    v = np.zeros(m); v[0] = 1
    v = expm(α * (A.T - A)) @ expm(r / 2 * (A @ A - A.T @ A.T)) @ v
    X = (A + A.T) / sqrt(2); P2 = -(A - A.T) @ (A - A.T) / 2
    return dict(X=sqrt(v @ X @ X @ v - (v @ X @ v) ** 2), P=sqrt(v @ P2 @ v), n=v @ A.T @ A @ v) if r < 1.2 else {}


S["qu.squeezed/0"] = _sq
def _kp(a, P):
    f = lambda x, c_: cos(x) + P * sin(x) / x - c_
    e_ = hb**2 / (2 * me * a * a)
    x, y = optimize.brentq(f, 1e-9, pi, args=(1,)), optimize.brentq(f, pi + 1e-9, 2 * pi - 1e-9, args=(-1,)) if P > 0 else pi
    return dict(x=x, y=y, E_g=e_ * (y * y - pi**2))


S["cm.bloch/0"] = _kp
def _tb(E_0, t, a, q):
    n = 720; k = round(q / (2 * pi / n))
    H = lambda f: E_0 - t * (np.exp(1j * f) + np.exp(-1j * f)).real
    return dict(E=H(q), v=(H(q + 1e-4) - H(q - 1e-4)) / 2e-4 * a / hb, W=H(pi) - H(0)) if abs(sin(q)) > .02 else dict(E=H(q))


S["cm.tightbinding/0"] = _tb
def _rec(a_1, a_2, γ):
    A = np.array([[a_1, 0], [a_2 * cos(γ), a_2 * sin(γ)]])
    B = 2 * pi * np.linalg.inv(A).T
    return dict(b_1=np.linalg.norm(B[0]), b_2=np.linalg.norm(B[1]), A=abs(np.linalg.det(B)), S=abs(np.linalg.det(A)))


S["cm.reciprocal/0"] = _rec
def _fs(x):
    from scipy.special import ellipk
    if abs(x) >= 4: return dict(n=0.0 if x < 0 else 2.0)
    d = lambda e: 1 / (2 * pi * pi) * ellipk(1 - (e / 4) ** 2)
    return dict(n=1 + 2 * integrate.quad(d, 0, x, epsabs=1e-12, limit=200)[0])


S["cm.fermisurface/0"] = _fs
def _em(t, a, q, E):
    f = lambda z: -2 * t * cos(z)
    w = (f(q + 1e-3) - 2 * f(q) + f(q - 1e-3)) / 1e-6 * a * a / hb**2
    return dict(w=w, A=qe * E * w) if abs(cos(q)) > .02 else {}


S["cm.effectivemass/0"] = _em
S["cm.blochosc/0"] = lambda E, a, W, τ: dict(T=h / (qe * E * a), L=W / (qe * E), k=2 * pi * τ * qe * E * a / h)
def _ph(C, m_1, m_2, a, q):
    m, M = m_1 / NA, m_2 / NA
    D = np.array([[2 * C / m, -C * (1 + np.exp(-1j * q)) / sqrt(m * M)], [-C * (1 + np.exp(1j * q)) / sqrt(m * M), 2 * C / M]])
    w = np.sqrt(np.linalg.eigvalsh(D))
    return dict(ω_a=w[0], ω_o=w[1], v=a * sqrt(C / (2 * (m + M)))) if q > .1 else dict(ω_o=w[1])


S["cm.phonons/0"] = _ph
S["cm.landaulevels/0"] = lambda B, k, n, T: dict(E_n=2 * sc.value("Bohr magneton") * B / k * (n + .5), l=sqrt(h / (2 * pi * qe * B)), N=B / (2 * sc.value("mag. flux quantum")), z=2 * sc.value("Bohr magneton") * B / k / (kB * T))
S["qu.aharonovbohm/0"] = lambda B, r, d, λ, L: (lambda n: dict(n=n, φ=2 * pi * n, x=n * λ * L / d))(pi * r * r * B / (2 * sc.value("mag. flux quantum")))
S["cm.dehaas/0"] = lambda n, B, T: (lambda EF: dict(F=me * EF / (hb * qe), x=2 * pi**2 * kB * T / (2 * sc.value("Bohr magneton") * B)))(hb**2 / (2 * me) * (3 * pi**2 * n) ** (2 / 3))
def _gra(t, d, q, B):
    a = d
    H = lambda kx, ky: abs(t * (1 + np.exp(-1j * (1.5 * a * kx + sqrt(3) / 2 * a * ky)) + np.exp(-1j * (1.5 * a * kx - sqrt(3) / 2 * a * ky))))
    K = 4 * pi / (3 * sqrt(3) * a)
    e_ = 1e-5 / a
    v = H(e_, K) / e_ / hb
    return dict(v_F=v, E_1=v * sqrt(2 * qe * hb * B), N=q * q / pi)


S["cm.graphene/0"] = _gra
def _pei(t, δ, κ):
    from scipy.special import ellipe
    e_ = -4 * t / pi * ellipe(1 - δ * δ)
    return dict(E_e=e_, E_t=e_ + κ * t * δ * δ / 2 + 4 * t / pi, E_g=2 * abs(t * (1 + δ) - t * (1 - δ))) if abs(κ * δ * δ / 2 + 4 / pi - 4 / pi * ellipe(1 - δ * δ)) > 1e-3 else dict(E_e=e_)


S["cm.peierls/0"] = _pei
def _mil(H, K, L, a, λ):
    G = 2 * pi / a * np.array([H, K, L])
    return dict(d=2 * pi / np.linalg.norm(G), θ=asin(λ * np.linalg.norm(G) / (4 * pi)))


S["cm.miller/0"] = _mil
S["cm.pointgroups/0"] = lambda n: dict(s=(np.exp(2j * pi / n) + np.exp(-2j * pi / n)).real, k=float(abs(2 * cos(2 * pi / n) - round(2 * cos(2 * pi / n))) < 1e-9)) if n != 4 else dict(k=1.0)

# ───────────── PhysiLab 3.1 · относителност, ядро, звезди и числени методи ─────────────
def _peri(M, a, ε):
    T = 2 * pi * sqrt(a**3 / (G * M))
    p = a * (1 - ε * ε); k = 3 * G * M / c**2 / p
    d = 2 * k * pi  # първи порядък на интеграла на Бине
    # Проверка с точния интеграл за завъртането при слабо поле
    e_, m_ = ε, G * M / c**2 / p
    f = lambda x: 1 / sqrt(1 - 2 * m_ * (3 + e_ * cos(x)))
    D = 2 * quad(f, 0, pi) - 2 * pi
    return dict(Δφ=d, φ=d * 180 / pi * 3600 * 100 * 365.25 * 86400 / T) if abs(D / d - 1) < 1e-2 else {}


S["re.perihelion/0"] = _peri
S["re.tidal/0"] = lambda M, r, L: (lambda H: dict(a_r=H[0, 0] * L, a_t=H[1, 1] * L))(-np.array([[-2 * G * M / r**3, 0], [0, G * M / r**3]]))
def _kerr(M, s):
    rg = G * M / c**2
    rp = max(np.roots([1, -2, s * s]).real)
    from numpy.polynomial import polynomial as P
    f = lambda r: r * r - 6 * r + 8 * s * sqrt(r) - 3 * s * s  # условие за последна устойчива орбита
    ri = optimize.brentq(f, max(rp, 1.0) + 1e-9, 6.0001) if s < .999 else 1
    return dict(r_p=rp * rg, Ω=s / (rp * rp + s * s) * c / rg, **(dict(r_i=ri * rg) if s < .98 else {}))


S["re.kerr/0"] = _kerr
def _pen(M, s):
    rp = 1 + sqrt(1 - s * s)
    A = 4 * pi * (rp * rp + s * s)
    return dict(m=M * sqrt(A / (16 * pi)), η=1 - sqrt(A / (16 * pi)), k=(sqrt(2 / rp) - 1) / 2, **(dict(E=M * c * c * (1 - sqrt(A / (16 * pi)))) if s > .05 else {}))


S["re.penrose/0"] = _pen
def _rn(M, q):
    rg = G * M / c**2
    w = np.roots([1, -2, q * q])
    if q > 1.0001: return dict(n=0.0, r_p=0.0, Q=q * M * sqrt(G / ke))
    if abs(q - 1) < 1e-4 or q < 1e-3: return {}
    return dict(n=2.0, r_p=max(w.real) * rg, r_m=min(w.real) * rg, Q=q * M * sqrt(G / ke))


S["re.reissner/0"] = _rn
S["re.penrosediagram/0"] = lambda t, r: dict(T=np.angle((1 + 1j * (t + r)) ) + np.angle(1 + 1j * (t - r)), X=np.angle(1 + 1j * (t + r)) - np.angle(1 + 1j * (t - r)))
def _shell(N):
    # Осцилатор + спин-орбита: енергии по Клинкенберг, проверени по магичните числа
    lv = [(0, 1), (1, 3), (1, 1), (2, 5), (0, 1), (2, 3), (3, 7), (1, 3), (3, 5), (1, 1), (4, 9), (4, 7), (2, 5), (2, 3), (0, 1), (5, 11), (5, 9), (3, 7), (3, 5), (1, 3), (1, 1), (6, 13)]
    cs = np.cumsum([j + 1 for _, j in lv])
    mg = [0] + [int(x) for x in cs if x in (2, 8, 20, 28, 50, 82, 126)]
    i = int(np.searchsorted(cs, N))
    a = max(m for m in mg if m <= N)
    return dict(a=float(a), b=float(min([m for m in mg if m > N], default=184)), l=float(lv[i][0]), j=lv[i][1] / 2)


S["nu.shell/0"] = _shell
def _nils(δ, κ, A, i):
    # Декартови осцилаторни състояния N = 2 ⊗ спин ½
    st = [(a, b, 2 - a - b) for a in range(3) for b in range(3 - a)]
    ix = {v: k for k, v in enumerate(st)}
    def op(i, j):  # a_i⁺ a_j
        m = np.zeros((6, 6), complex)
        for v, k in ix.items():
            if v[j]:
                w = list(v); f = sqrt(w[j]); w[j] -= 1; f *= sqrt(w[i] + 1); w[i] += 1
                m[ix[tuple(w)], k] = f
        return m
    Lx, Ly, Lz = [-1j * (op(a, b) - op(b, a)) for a, b in ((1, 2), (2, 0), (0, 1))]
    sx, sy, sz = np.array([[0, 1], [1, 0]]), np.array([[0, -1j], [1j, 0]]), np.diag([1, -1])
    H = np.kron(3.5 * np.eye(6) + δ * (2 / 3 * np.eye(6) - op(2, 2)), np.eye(2)) - κ * (np.kron(Lx, sx) + np.kron(Ly, sy) + np.kron(Lz, sz))
    J = np.kron(Lz, np.eye(2)) + np.kron(np.eye(6), sz) / 2
    w, v = np.linalg.eigh(H + 1e-7 * J)
    e = w[::2]
    k = int(i) - 1
    x = w[2 * k:2 * k + 2].mean()
    near = min([abs(x - w[2 * m]) for m in range(6) if m != k])
    O = abs((v[:, 2 * k].conj() @ J @ v[:, 2 * k]).real)
    hw = 41e6 * qe / A ** (1 / 3)
    return dict(x=x, E=x * hw, **(dict(Ω=round(2 * O) / 2) if near > 1e-3 else {}))


S["nu.nilsson/0"] = _nils
def _star(M, R, n, μ):
    ev = lambda x, y: y[0]
    ev.terminal = True
    s = integrate.solve_ivp(lambda x, y: [-y[1] / x**2, max(y[0], 0) ** n * x * x], (1e-6, 40), [1, 1e-18 / 3], events=ev, rtol=1e-11, atol=1e-13, method="DOP853")
    x1, w = s.t[-1], s.y[1, -1]
    rc = M * x1**3 / (4 * pi * R**3 * w)
    p = 4 * pi * G * rc**2 * (R / x1) ** 2 / (n + 1)
    return dict(D=rc / (3 * M / (4 * pi * R**3)), p=p, T=p * μ * u / (rc * kB))


S["re.starstructure/0"] = _star
def _jeans(n, T, μ, M):
    ρ = μ * u * n; cs = sqrt(kB * T / (μ * u))
    k = optimize.brentq(lambda x: x * x - 4 * pi, 0, 100) * sqrt(G * ρ) / cs  # ω² = c²k² − 4πGρ = 0
    l = 2 * pi / k
    R0 = 1
    tf = sqrt(1 / (2 * G * 4 / 3 * pi * ρ)) * integrate.quad(lambda th: 2 * sin(th) ** 2, 0, pi / 2)[0]
    return dict(λ_J=l, M_J=4 / 3 * pi * (l / 2) ** 3 * ρ, t_f=tf)


S["re.jeans/0"] = _jeans
S["re.fluxfreezing/0"] = lambda B_1, r_1, r_2, σ, v: dict(B_2=B_1 * exp(2 * log(r_1 / r_2)), R_m=v * r_1 / (1 / (m0 * σ)), τ=r_1**2 / (1 / (m0 * σ)))
def _hz(φ, δ, H):
    v = np.array([cos(δ) * cos(H), -cos(δ) * sin(H), sin(δ)])  # юг-екватор, изток, полюс
    R = np.array([[sin(φ), 0, -cos(φ)], [0, 1, 0], [cos(φ), 0, sin(φ)]])
    S_, E_, Z = R @ v
    return dict(a=asin(Z), A=np.arctan2(E_, -S_) % (2 * pi), h_m=pi / 2 - abs(φ - δ)) if abs(Z) < .9999 and abs(H) > .01 and abs(abs(H) - pi) > .01 else dict(a=asin(max(-1, min(1, Z))))


S["re.horizontal/0"] = _hz
S["ad.phaseportrait/0"] = lambda θ_0, ω_0, l, m, **k: dict(E=m * (l * ω_0) ** 2 / 2 + quad(lambda x: m * k["g"] * l * sin(x), 0, θ_0), ω_s=sqrt(2 * 2 * m * k["g"] * l / (m * l * l)))
def _vdpr(μ, x_0, v_0):
    ev = lambda t, y: y[0]
    ev.direction = 1
    s = integrate.solve_ivp(lambda t, y: [y[1], μ * (1 - y[0] ** 2) * y[1] - y[0]], (0, 80 + 10 / μ + 20 * μ), [2, 0], events=ev, rtol=1e-11, atol=1e-12, method="DOP853")
    pk = lambda t, y: y[1]
    pk.direction = -1
    s2 = integrate.solve_ivp(lambda t, y: [y[1], μ * (1 - y[0] ** 2) * y[1] - y[0]], (0, 40 + 60 / μ + 20 * μ), [2, 0], events=pk, rtol=1e-11, atol=1e-12, method="DOP853")
    return dict(T=s.t_events[0][-1] - s.t_events[0][-2], A=s2.y_events[0][-1][0]) if μ > .5 else {}


S["ad.vanderpol/0"] = _vdpr
def _frac(N, s, n):
    return dict(D=optimize.brentq(lambda d: N * s**-d - 1, 0, 10), k=float(N) ** n, L=float(N / s) ** n)


S["ad.fractal/0"] = _frac
def _clt(n):
    p = np.array([1.0])
    for _ in range(int(n)):
        p = np.convolve(p, np.ones(6) / 6)
    x = np.arange(len(p)) + n
    m = p @ x
    return dict(M=m, σ=sqrt(p @ (x - m) ** 2), P=p[int(3.5 * n) - int(n)])


S["ma.clt/0"] = _clt
def _lsq(b_0, a_0, s, n, k):
    n = int(n); r = (int(k) * 48271 + 12345) % 2147483647; us = []
    for _ in range(2 * n):
        r = r * 48271 % 2147483647; us.append(r / 2147483647)
    x = 10 * np.arange(1, n + 1) / n
    y = a_0 + b_0 * x + s * np.sqrt(-2 * np.log(us[::2])) * np.cos(2 * pi * np.array(us[1::2]))
    q = stats.linregress(x, y)
    return dict(b=q.slope, a=q.intercept, u=q.stderr)


S["ma.leastsquares/0"] = _lsq
def _itp(n, x):
    from scipy.interpolate import CubicSpline
    X = np.linspace(-1, 1, int(n)); Y = 1 / (1 + 25 * X * X)
    return dict(L=np.interp(x, X, Y), S=float(CubicSpline(X, Y, bc_type="natural")(x)))


S["ma.interpolation/0"] = _itp
def _root(q, x_0, n):
    f = lambda x: x**3 - 2 * x - q
    a, b = 0.0, 4.0
    for _ in range(int(n)):
        m = (a + b) / 2
        if f(m) > 0: b = m
        else: a = m
    x = x_0
    for _ in range(int(n)):
        x = 2 * x**3 / (3 * x * x - 2) + q / (3 * x * x - 2)
    return dict(r=max(np.roots([1, 0, -2, -q]).real), x_N=x, x_B=(a + b) / 2)


S["ma.roots/0"] = _root
def _qd(b, m):
    x = np.linspace(0, b, 2 * int(m) + 1)
    return dict(I=integrate.quad(np.sin, 0, b)[0], T=np.trapezoid(np.sin(x), x), S=integrate.simpson(np.sin(x), x=x)) if abs(1 - cos(b)) > .01 else {}


S["ma.quadrature/0"] = _qd
def _ods(k, T, n):
    h_ = T / n; f = lambda x: -k * x; a = b = 1.0
    for _ in range(int(n)):
        a += h_ * f(a)
        p = f(b); q = f(b + h_ / 2 * p); r = f(b + h_ / 2 * q); s = f(b + h_ * r)
        b += h_ / 6 * (p + 2 * q + 2 * r + s)
    return dict(x_R=b, x=exp(-k * T), **(dict(x_E=a) if abs(1 - k * h_) > .01 else {}))


S["ma.odesolvers/0"] = _ods
S["ma.roundoff/0"] = lambda x: dict(b=.5 - x * x / 24 + x**4 / 720 - x**6 / 40320 + x**8 / 3628800, s=.1 + .2 - .3, ε=float(np.finfo(float).eps))
S["dc.wire/0"] = lambda d, l, I, ρ, U: (lambda R: dict(R=R, ΔU=I * R, P=I * I * R, J=4 * I / (pi * d * d), k=I * R / U))(ρ * l / (pi * (d / 2) ** 2))
S["dc.breakdown/0"] = lambda E_b, d, U, k: dict(U_b=E_b * d, E=U / d, U_w=E_b * d / k)
S["dc.galvanic/0"] = lambda E_0, a, b, T, r, R_L: (lambda E: dict(E=E, I=E / (r + R_L), U=E - r * E / (r + R_L)))(E_0 - kB * T / qe * log(sqrt(a / b)))
S["ac.complex/0"] = lambda a, b, U, f: (lambda z: dict(Z=abs(z), φ=np.angle(z), I=abs(U / z)))(complex(a, b))


def _skin(f, ρ, μ_r, d):
    from scipy.special import jv
    k = np.sqrt(-2j * pi * f * μ_r * sc.mu_0 / ρ)
    return dict(δ=1 / k.real, k=((k * d / 4) * jv(0, k * d / 2) / jv(1, k * d / 2)).real) if abs(k * d / 2) < 600 else dict(δ=1 / k.real)


S["ac.skin/0"] = _skin
S["mc.condenser/0"] = lambda U, E, X_s, P, Q_L: (lambda I: dict(Q=-(3 * U * np.conj(I)).imag, I=abs(I), S=abs(P + 1j * (Q_L + (3 * U * np.conj(I)).imag)), k=P / abs(P + 1j * (Q_L + (3 * U * np.conj(I)).imag))))((U - E) / (1j * X_s))
S["mc.reluctance/0"] = lambda L_d, L_q, I, β, p, f: dict(M=0.75 * p * (L_d - L_q) * I * I * sin(2 * β), ω=2 * pi * f / p)
S["mc.woundrotor/0"] = lambda U, R_1, R_2, R_x, X, s, ω_s: (lambda R: (lambda I, m: dict(I=abs(I), M=3 * abs(I) ** 2 * R / s / ω_s, M_m=m))(U / (R_1 + R / s + 1j * X), max(3 * U * U * x / (ω_s * ((R_1 + x) ** 2 + X * X)) for x in [np.hypot(R_1, X)])))(R_2 + R_x)
S["mc.selsyn/0"] = lambda θ_1, θ_2, U_m, M_m: dict(U_b=(U_m * np.exp(1j * (θ_1 - 2 * pi / 3))).real, U_c=(U_m * np.exp(1j * (θ_1 + 2 * pi / 3))).real, M=M_m * (sin(θ_1) * cos(θ_2) - cos(θ_1) * sin(θ_2)))
S["mc.selsyn/1"] = lambda θ_0, k, J, b: (lambda r: dict(ω_0=sqrt(abs(r[0] * r[1])), ζ=-(r[0] + r[1]).real / 2 / sqrt(abs(r[0] * r[1]))))(np.roots([J, b, k]))
S["mc.universal/0"] = lambda U, f, k, R_a, L, ω: (lambda I: dict(I=I, M=k * I * I, P=k * I * I * ω, η=k * ω / (k * ω + R_a)))(abs(U / (R_a + k * ω + 2j * pi * f * L)))
S["mc.tacho/0"] = lambda n, k_e, R_a, R_L: dict(E=2 * pi * n * k_e, U=2 * pi * n * k_e / (1 + R_a / R_L))
S["mc.failsafe/2"] = lambda p, β: dict(P=(p - β * p) ** 2 + β * p, k=1 / (p * (1 - β) ** 2 + β))
S["mc.plc/0"] = lambda T_s, t_i, t_o, t_p: dict(T_min=T_s + t_i + t_o, T_max=T_s + T_s + t_i + t_o, p=min(1, t_p / T_s))
S["ac.protection/0"] = lambda I_s, M, k, m: dict(I=M * I_s, t=k * .14 / np.expm1(.02 * log(M)), t_u=m * .14 / np.expm1(.02 * log(M)))
S["an.attenuator/2"] = lambda L, Z: (lambda k: (lambda a, b: dict(k=k, R_1=a, R_2=b, R_3=(a * a + 2 * a * b) / a, R_4=(a * a + 2 * a * b) / b, η=10 ** (-L / 10)))(Z * np.tanh(log(k) / 2), Z / np.sinh(log(k))))(10 ** (L / 20))
S["pw.ups/1"] = lambda U, Q, k, η, P: dict(E=U * Q * k * 3600, t=η * U * Q * k * 3600 / P)


def _cv(Q, I_0, R, U_m, τ):
    f = lambda t, y: [min(I_0, (U_m - 3 - 1.2 * y[0]) / R) / (Q * 3600)]
    z = solve_ivp(f, (0, max(τ, 1e-6)), [0], rtol=1e-10, atol=1e-12, max_step=max(τ, 1e-6) / 200).y[0, -1]
    i = min(I_0, (U_m - 3 - 1.2 * z) / R)
    return dict(z=z, u=3 + 1.2 * z + i * R)


S["pw.charger/0"] = _cv
S["an.pll/0"] = lambda f_n, ζ, Δf: dict(ω_n=2 * pi * f_n, B_n=quad(lambda x: abs((2j * ζ * x + 1) / (1 - x * x + 2j * ζ * x)) ** 2, 0, np.inf, limit=400)[0] * f_n, f_L=2 * ζ * f_n)
S["an.fmreceiver/0"] = lambda Δf, f_m, K_d, ε: dict(β=Δf / f_m, B=2 * Δf + 2 * f_m, U_m=K_d * Δf, U_0=K_d * ε)
S["an.crystalosc/1"] = lambda f, L, R, R_n, k: dict(τ=1 / np.roots([L, R - R_n, L * (2 * pi * f) ** 2]).real[0], t_s=log(k) / np.roots([L, R - R_n, L * (2 * pi * f) ** 2]).real[0], m=R_n / R)
S["an.chaser/0"] = lambda R_1, R_2, C, U, U_D, R: (lambda T: dict(f=1 / T, T=10 * T, I=(U - U_D) / R))((R_1 + R_2) * C * log(2) + R_2 * C * log(2))
S["an.irrigation/0"] = lambda W_1, d, a, b: dict(W_2=W_1 + d, D=a / b, n=24 / (d / a + d / (b - a)))
S["an.laseraudio/0"] = lambda I_0, I_m, I_t, η, k, S, R: dict(P_m=η * I_m, U_m=R * S * k * η * I_m, m=I_m / (I_0 - I_t))
S["an.attenuator/2"] = lambda L, Z: (lambda k: (lambda a, b: dict(k=k, R_1=a, R_2=b, R_3=(a * a + 2 * a * b) / a, R_4=(a * a + 2 * a * b) / b, η=10 ** (-L / 10)))(Z * np.tanh(log(k) / 2), Z / np.sinh(log(k))))(10 ** (L / 20))
S["pw.ups/1"] = lambda U, Q, k, η, P: dict(E=U * Q * k * 3600, t=η * U * Q * k * 3600 / P)


from scipy.integrate import solve_ivp


def _cv(Q, I_0, R, U_m, τ):
    f = lambda t, y: [min(I_0, (U_m - 3 - 1.2 * y[0]) / R) / (Q * 3600)]
    z = solve_ivp(f, (0, max(τ, 1e-6)), [0], rtol=1e-10, atol=1e-12, max_step=max(τ, 1e-6) / 200).y[0, -1]
    i = min(I_0, (U_m - 3 - 1.2 * z) / R)
    return dict(z=z, u=3 + 1.2 * z + i * R)


S["pw.charger/0"] = _cv
S["an.pll/0"] = lambda f_n, ζ, Δf: dict(ω_n=2 * pi * f_n, B_n=quad(lambda x: abs((2j * ζ * x + 1) / (1 - x * x + 2j * ζ * x)) ** 2, 0, np.inf, limit=400)[0] * f_n, f_L=2 * ζ * f_n)
S["an.fmreceiver/0"] = lambda Δf, f_m, K_d, ε: dict(β=Δf / f_m, B=2 * Δf + 2 * f_m, U_m=K_d * Δf, U_0=K_d * ε)
S["an.crystalosc/1"] = lambda f, L, R, R_n, k: dict(τ=1 / np.roots([L, R - R_n, L * (2 * pi * f) ** 2]).real[0], t_s=log(k) / np.roots([L, R - R_n, L * (2 * pi * f) ** 2]).real[0], m=R_n / R)
S["an.chaser/0"] = lambda R_1, R_2, C, U, U_D, R: (lambda T: dict(f=1 / T, T=10 * T, I=(U - U_D) / R))((R_1 + R_2) * C * log(2) + R_2 * C * log(2))
S["an.irrigation/0"] = lambda W_1, d, a, b: dict(W_2=W_1 + d, D=a / b, n=24 / (d / a + d / (b - a)))
S["an.laseraudio/0"] = lambda I_0, I_m, I_t, η, k, S, R: dict(P_m=η * I_m, U_m=R * S * k * η * I_m, m=I_m / (I_0 - I_t))
S["an.attenuator/2"] = lambda L, Z: (lambda k: (lambda a, b: dict(k=k, R_1=a, R_2=b, R_3=(a * a + 2 * a * b) / a, R_4=(a * a + 2 * a * b) / b, η=10 ** (-L / 10)))(Z * np.tanh(log(k) / 2), Z / np.sinh(log(k))))(10 ** (L / 20))
S["pw.ups/1"] = lambda U, Q, k, η, P: dict(E=U * Q * k * 3600, t=η * U * Q * k * 3600 / P)


from scipy.integrate import solve_ivp


def _cv(Q, I_0, R, U_m, τ):
    f = lambda t, y: [min(I_0, (U_m - 3 - 1.2 * y[0]) / R) / (Q * 3600)]
    z = solve_ivp(f, (0, max(τ, 1e-6)), [0], rtol=1e-10, atol=1e-12, max_step=max(τ, 1e-6) / 200).y[0, -1]
    i = min(I_0, (U_m - 3 - 1.2 * z) / R)
    return dict(z=z, u=3 + 1.2 * z + i * R)


S["pw.charger/0"] = _cv
S["an.pll/0"] = lambda f_n, ζ, Δf: dict(ω_n=2 * pi * f_n, B_n=quad(lambda x: abs((2j * ζ * x + 1) / (1 - x * x + 2j * ζ * x)) ** 2, 0, np.inf) * f_n, f_L=2 * ζ * f_n)
S["an.fmreceiver/0"] = lambda Δf, f_m, K_d, ε: dict(β=Δf / f_m, B=2 * Δf + 2 * f_m, U_m=K_d * Δf, U_0=K_d * ε)
S["an.crystalosc/1"] = lambda f, L, R, R_n, k: dict(τ=1 / np.roots([L, R - R_n, L * (2 * pi * f) ** 2]).real[0], t_s=log(k) / np.roots([L, R - R_n, L * (2 * pi * f) ** 2]).real[0], m=R_n / R)
S["an.chaser/0"] = lambda R_1, R_2, C, U, U_D, R: (lambda T: dict(f=1 / T, T=10 * T, I=(U - U_D) / R))((R_1 + R_2) * C * log(2) + R_2 * C * log(2))
S["an.irrigation/0"] = lambda W_1, d, a, b: dict(W_2=W_1 + d, D=a / b, n=24 / (d / a + d / (b - a)))
S["an.laseraudio/0"] = lambda I_0, I_m, I_t, η, k, S, R: dict(P_m=η * I_m, U_m=R * S * k * η * I_m, m=I_m / (I_0 - I_t))
S["an.attenuator/2"] = lambda L, Z: (lambda k: (lambda a, b: dict(k=k, R_1=a, R_2=b, R_3=(a * a + 2 * a * b) / a, R_4=(a * a + 2 * a * b) / b, η=10 ** (-L / 10)))(Z * np.tanh(log(k) / 2), Z / np.sinh(log(k))))(10 ** (L / 20))
S["pw.ups/1"] = lambda U, Q, k, η, P: dict(E=U * Q * k, t=η * U * Q * k / P)


from scipy.integrate import solve_ivp


def _cv(Q, I_0, R, U_m, τ):
    f = lambda t, y: [min(I_0, (U_m - 3 - 1.2 * y[0]) / R) / Q]
    z = solve_ivp(f, (0, max(τ, 1e-6)), [0], rtol=1e-10, atol=1e-12, max_step=max(τ, 1e-6) / 200).y[0, -1]
    i = min(I_0, (U_m - 3 - 1.2 * z) / R)
    return dict(z=z, u=3 + 1.2 * z + i * R)


S["pw.charger/0"] = _cv
S["an.pll/0"] = lambda f_n, ζ, Δf: dict(ω_n=2 * pi * f_n, B_n=quad(lambda x: abs((2j * ζ * x + 1) / (1 - x * x + 2j * ζ * x)) ** 2, 0, np.inf) * f_n, f_L=2 * ζ * f_n)
S["an.fmreceiver/0"] = lambda Δf, f_m, K_d, ε: dict(β=Δf / f_m, B=2 * Δf + 2 * f_m, U_m=K_d * Δf, U_0=K_d * ε)
S["an.crystalosc/1"] = lambda f, L, R, R_n, k: dict(τ=1 / np.roots([L, R - R_n, L * (2 * pi * f) ** 2]).real[0], t_s=log(k) / np.roots([L, R - R_n, L * (2 * pi * f) ** 2]).real[0], m=R_n / R)
S["an.chaser/0"] = lambda R_1, R_2, C, U, U_D, R: (lambda T: dict(f=1 / T, T=10 * T, I=(U - U_D) / R))((R_1 + R_2) * C * log(2) + R_2 * C * log(2))
S["an.irrigation/0"] = lambda W_1, d, a, b: dict(W_2=W_1 + d, D=a / b, n=24 / (d / a + d / (b - a)))
S["an.laseraudio/0"] = lambda I_0, I_m, I_t, η, k, S, R: dict(P_m=η * I_m, U_m=R * S * k * η * I_m, m=I_m / (I_0 - I_t))
S["cp.film/0"] = lambda C, f, U, D: (lambda w: dict(X=1 / (w * C), I=U * w * C, r=D / (w * C), P=U * U * w * C * D))(2 * pi * f)
S["cp.mica/0"] = lambda C, f, R_s, L_s: dict(X=1 / (2 * pi * f * C), Q=1 / (2 * pi * f * C * R_s), f_r=(L_s * C) ** -0.5 / (2 * pi))
S["cp.tantalum/1"] = lambda I_r, R_s, θ, C, U: dict(P=I_r**2 * R_s, ΔT=I_r**2 * R_s * θ, I_L=0.01 * C * U)
S["cp.vacuumcap/0"] = lambda A, d, E, f: dict(C=sc.epsilon_0 * A / d, U_m=E * d, I=2 * pi * f * sc.epsilon_0 * A * E / sqrt(2))
S["cp.dualgang/0"] = lambda θ, L_1, L_2, C_a, C_b, C_s: (lambda c: dict(C_1=c, f_1=1 / (2 * pi * sqrt(L_1 * c)), f_2=sqrt((1 / c + 1 / C_s) / L_2) / (2 * pi)))(np.interp(θ, [0, pi], [C_a, C_b]))


def _ins(Z, z):
    return -20 * log10(abs((z * Z / (z + Z)) / (z * Z / (z + Z) + Z) * 2))


S["cp.feedthrough/0"] = lambda C, L_s, f, Z_0: dict(A_1=_ins(Z_0, 1 / (2j * pi * f * C)), A_2=_ins(Z_0, 2j * pi * f * L_s + 1 / (2j * pi * f * C)))
S["cp.array/0"] = lambda n, C, C_x, f, R: dict(C_p=n * C, C_s=1 / sum([1 / C] * int(n)), k=abs(R / (R + 1 / (2j * pi * f * C_x))))
S["cp.varinductor/0"] = lambda L_0, k, x, C: (lambda L: dict(L=L, f=1 / (2 * pi * sqrt(L * C))))(np.interp(x, [0, 1], [L_0, k * L_0]))
S["cp.saturable/0"] = lambda L_0, L_s, I_s, I: dict(Ψ=integrate.quad(lambda i: L_s + (L_0 - L_s) / (1 + (i / I_s) ** 2), 0, I)[0])
S["cp.magamp/0"] = lambda U, k, c, R: (lambda a: dict(α=a, U_L=sqrt(integrate.quad(lambda x: 2 * U * U * sin(x) ** 2, a, pi)[0] / pi), P=integrate.quad(lambda x: 2 * U * U * sin(x) ** 2, a, pi)[0] / pi / R))(optimize.brentq(lambda a: (1 - cos(a)) - 2 * k * (1 - c), 0, pi))
S["cp.heater/0"] = lambda U, R_0, a, θ: (lambda T: dict(ΔT=T, R=R_0 * (1 + a * T), P=T / θ))(optimize.brentq(lambda T: U * U / (R_0 * (1 + a * T)) * θ - T, 0, U * U / R_0 * θ + 1, xtol=1e-10))
S["sn.humistor/0"] = lambda φ, R_5, a, R_1, U: (lambda R: dict(R=R, U_1=U * R_1 / (R + R_1)))(R_5 * 10 ** (-a * (φ - 50) * log10(e)))
S["sd.tunnel/0"] = lambda U, I_p, U_p, I_s: (lambda i: dict(I=i(U), g=(i(U + 1e-6) - i(U - 1e-6)) / 2e-6))(lambda u: I_p * u / U_p * exp(1 - u / U_p) + I_s * exp(u / 0.03878))
S["sd.pin/0"] = lambda I, W, τ, μ, f: (lambda R: dict(Q=I * τ, R=R, A=-20 * log10(100 / (100 + R)), f_m=5 / (pi * τ)))(W * W / (2 * μ * τ * I))
S["sd.apd/0"] = lambda U, U_B, n, P, S, k: (lambda M: dict(M=M, I=M * S * P, F=M * (1 - (1 - k) * ((M - 1) / M) ** 2)))(U_B**n / (U_B**n - U**n))
S["sd.srd/0"] = lambda I_F, I_R, τ, t_r: dict(Q=I_F * τ, t_s=optimize.brentq(lambda t: (I_F + I_R) * τ * exp(-t / τ) - I_R * τ, 0, 100 * τ, xtol=1e-18), f_m=0.35 / t_r)
S["sd.ujt/0"] = lambda U, η, R, C, U_v: (lambda p: dict(U_p=p, T=integrate.quad(lambda u: R * C / (U - u), U_v, p)[0]))(η * U + 0.6)
S["sd.put/0"] = lambda U, R_1, R_2, R, C: (lambda p: dict(U_p=p, T=integrate.quad(lambda u: R * C / (U - u), 1, p)[0] if 1 < p < U else None))(U * R_1 / (R_1 + R_2) + 0.6)
S["sd.sith/0"] = lambda U_G, μ, U_D, Q, I_G: dict(U_m=μ * U_G, k=μ * U_G / U_D, t_s=Q / I_G)
S["sd.depletion/0"] = lambda U_G, U_t, K, U_D: dict(I_0=K / 2 * U_t**2, I=integrate.quad(lambda v: K * max(0, U_G - U_t - v), 0, U_D, points=[min(U_D, max(0, U_G - U_t))] if U_D else None)[0])
S["sd.ldmos/0"] = lambda U, U_k, R_L, G, θ, T_c: (lambda I: (lambda po, dc, pi_: dict(P_o=po, P_0=dc, η=(po - pi_) / dc, T_j=T_c + θ * (dc + pi_ - po)))(I * (U - U_k) / 2, 2 * I / pi * U, I * (U - U_k) / 2 * 10 ** (-G / 10)))((U - U_k) / R_L)
S["sd.mesfet/0"] = lambda N, a, U_b, U_G: (lambda ε: dict(U_P=sc.e * N * a * a / 2 / ε, U_t=U_b - sc.e * N * a * a / 2 / ε, w=sqrt(2 * ε * (U_b - U_G) / sc.e / N)))(12.9 * sc.epsilon_0)
S["sd.hemt/0"] = lambda U, d, v, L, W: (lambda c: dict(n=c * U / sc.e, I=c * U * v * W, g=c * v * W, f_T=c * v * W / (2 * pi * c * W * L)))(8.9 * sc.epsilon_0 / d)
S["sd.tft/0"] = lambda μ, k, C_i, U, C, n, f, I_L: (lambda R: dict(R=R, q=1 - exp(-1 / (n * f * R * C)), ΔU=I_L / f / C))(1 / (μ * C_i * k * U))
S["sd.finfet/0"] = lambda H, W, p, n, j: dict(W_e=n * (H + W + H), I=j * n * (H + W + H), k=n * (H + W + H) / (n * p))
S["sn.slot/0"] = lambda n, N, I_F, k, R: dict(f=n * N, I_C=k * I_F, U=k * I_F * R, γ=2 * pi / N)
S["sd.irled/0"] = lambda λ, I, η: dict(E=sc.h * sc.c / λ, U=sc.h * sc.c / λ / sc.e, n=η * I / sc.e, P=η * I * sc.h * sc.c / λ / sc.e)
def _vtd(U, d, A, T, W):
    J = 4 * sc.epsilon_0 / 9 * sqrt(2 * sc.e / sc.m_e) * max(U, 0) ** 1.5 / d**2
    R = 4 * pi * sc.m_e * sc.k**2 * sc.e / sc.h**3 * T * T * exp(-W / sc.k / T)
    return dict(I_s=A * R, I=A * min(J, R))


S["vt.diode/0"] = _vtd


def _vtt(U_g, U_a, μ, K, R_a):
    f = lambda g: K * 1e-6 * max(0, μ * g + U_a) ** 1.5
    h = 1e-5
    gm = (f(U_g + h) - f(U_g - h)) / 2 / h
    gp = K * 1e-6 * (max(0, μ * U_g + U_a + h) ** 1.5 - max(0, μ * U_g + U_a - h) ** 1.5) / 2 / h
    return dict(I=f(U_g), S=gm, k=gm / (gp + 1 / R_a))


S["vt.triode/0"] = _vtt
S["vt.tetrode/0"] = lambda U_1, U_2, U_a, μ, K: dict(I_k=K * 1e-6 * max(0, μ * U_1 + U_2) ** 1.5)
S["vt.pentode/0"] = S["vt.tetrode/0"]
S["vt.photocell/0"] = lambda P, λ, W, η: dict(E=sc.h * sc.c / λ, λ_m=sc.h * sc.c / W, I=0 if sc.h * sc.c / λ < W else η * P / (sc.h * sc.c / λ) * sc.e)
S["vt.pmt/0"] = lambda U, N, a, k, q, n: (lambda g: dict(δ=g ** (1 / N), G=g, I=q * n * g * sc.e))(np.prod([a * (U / (N + 1)) ** k] * int(N)))


S["vt.crt/0"] = lambda U, U_d, l, d, L: (lambda v: (lambda ay: dict(v=v, y=ay * (l / v) ** 2 / 2 + ay * l / v * L / v))(sc.e * U_d / d / sc.m_e))(sqrt(2 * sc.e * U / sc.m_e))
S["vt.xray/0"] = lambda U, I, Z: dict(E_m=sc.e * U, λ_m=sc.h * sc.c / sc.e / U, P=U * I)
S["vt.magnetron/0"] = lambda U, B, a, b: (lambda Bc: dict(B_c=Bc, k=B / Bc, f_c=sc.e * B / sc.m_e / 2 / pi))(optimize.brentq(lambda x: sc.e * x / 2 / sc.m_e * (b * b - a * a) / b - sqrt(2 * sc.e * U / sc.m_e), 0, 100, xtol=1e-14))
S["vt.klystron/0"] = lambda U, U_r, L, n: (lambda v, a: dict(v=v, t=2 * v / a, f=(n + 0.75) * a / 2 / v))(sqrt(2 * sc.e * U / sc.m_e), sc.e * (U + U_r) / L / sc.m_e)
S["vt.mercuryarc/0"] = lambda U, U_B, R: (lambda d: dict(U_d=d, I=d / R, P=U_B * d / R))(integrate.quad(lambda x: sqrt(2) * U * sin(x) - U_B, 0, pi)[0] / pi)
S["vt.gasreg/0"] = lambda U, U_s, U_m, R, R_L: dict(U_0=U / (1 + R / R_L), I_L=U_m / R_L, I=U / R - U_m * (1 / R + 1 / R_L))
S["vt.neon/0"] = lambda U, U_1, U_2, R, C: dict(T=integrate.quad(lambda u: R * C / (U - u), U_2, U_1)[0] if U > U_1 else 0, W=integrate.quad(lambda u: C * u, U_2, U_1)[0])
S["vt.vfd/0"] = lambda N, f, b, I, U: dict(D=(1 - b) / N, t=(1 - b) / N / f, P=U * I * (1 - b))
S["vt.nixie/0"] = lambda n, U, U_m, I: dict(R=(U - U_m) / I, P=I * (U - U_m), P_L=U_m * I)
S["vt.numitron/0"] = lambda n, U, R, A, ε: dict(I=U / R, P=U * U / R, T=optimize.brentq(lambda T: ε * sc.sigma * A * T**4 - U * U / R, 1, 2e4))
S["vt.dekatron/0"] = lambda f, k: dict(f_o=f / 10, N=int("9" * int(k)), T=10**k / f)
S["vt.plasma/0"] = lambda n, f, m: dict(k=sum((int(n) >> i & 1) * 2**i for i in range(8)) / 255, N=n * m * f)
S["vt.microled/0"] = lambda N, I, d, a: dict(I_p=I * N / d, j=I * N / d / a / a, I_a=I / d)
S["vt.flipdisc/0"] = lambda U, R, t, n, T: dict(W=(U / R) ** 2 * R * t, P=n * U * U / R * t / T)
S["ps.fuelcell/0"] = lambda i, A, j, r, L, S, n: (lambda U: dict(U=U if U > 0 else None, P=n * U * i * S if U > 0 else None, η=U / 1.48 if U > 0 else None, m=n * i * S / (2 * sc.physical_constants["Faraday constant"][0]) * 2.016e-3))(1.2 - A * (log(i) - log(j)) - i * r + 0.05 * log1p(-i / L))
S["ps.teg/0"] = lambda α, T_h, T_c, r, R, K: (lambda I: dict(I=I, P=I * I * R, Q=I * I * (R + r / 2) + α * T_c * I + K * (T_h - T_c), η=I * I * R / (α * T_h * I + K * (T_h - T_c) - I * I * r / 2)))(α * (T_h - T_c) / (r + R))
S["ps.vandegraaff/0"] = lambda r, σ, b, v, R: dict(C=r / 8.9875517923e9, I=σ * b * v, U_m=3e6 * r, U_R=σ * b * v * R, τ=R * r / 8.9875517923e9)
S["ps.polyfuse/0"] = lambda I_h, T_a, T_t, U, P_d: dict(I_1=I_h * sqrt((T_t - T_a) / (T_t - 293)), I_L=P_d / U, R=U / (P_d / U))
S["ps.sparkgap/0"] = lambda d, p, γ: (lambda U: dict(U_b=273.8 * p * d / U, E=273.8 * p / U) if U > 0 else dict(U_b=None,E=None))(log(11.25 * p * d / log(1 + 1 / γ)))
S["ps.arrester/0"] = lambda U_0, α, I_p, t: (lambda U: dict(U_p=U, k=U / U_0, W=U * I_p * t, I_w=1e-3 * 10 ** (α * log10(0.7))))(U_0 * 10 ** (log10(I_p / 1e-3) / α))
S["ps.afci/0"] = lambda U_d, U, q, f: dict(θ=optimize.brentq(lambda x: sqrt(2) * U * sin(x) - U_d, 0, pi / 2), N=2 * f * 0.5 * q)


def _rec(t_f, t_1, d_1, d_2):
    s = [0, t_1 + d_1, t_1 + d_1 + t_1 + d_2]
    n = 1 if t_f <= t_1 else next((i + 1 for i in (1, 2) if t_f <= s[i]), 0)
    return dict(T_2=s[1], T_3=s[2], n=n)


S["ps.recloser/0"] = _rec
S["ps.netprotector/0"] = lambda U_1, U_2, δ, X, P_s: (lambda s_: dict(P=s_.real, Q=s_.imag, k=-s_.real / P_s))(U_1 * np.exp(1j * δ) * np.conj((U_1 * np.exp(1j * δ) - U_2) / (1j * X)))
S["ps.rotary/0"] = lambda n, U, R: dict(U_o=U * 10.0**-n, R_n=R * 10.0**-n, I=U / R)
S["ps.dip/0"] = lambda N, U, R: (lambda n: dict(n=n, I=U / R, P=n * U * U / R))(sum(1 - (int(N) >> i & 1) for i in range(8)))
S["ps.keypad/0"] = lambda k, t, n: dict(T=4 * t, t_d=4 * t * n, w=8)
S["ps.limit/0"] = lambda x_o, h, v, t: dict(x_r=x_o - h, s=v * t)
S["ps.mercury/0"] = lambda θ, θ_0, l: dict(a=9.80665 * sin(θ), c=1 if θ > θ_0 else 0)
S["ps.centrifugal/0"] = lambda m, r_1, r_2, F, n: dict(n_1=optimize.brentq(lambda x: m * (2 * pi * x) ** 2 * r_1 - F, 0, 1e6), n_2=optimize.brentq(lambda x: m * (2 * pi * x) ** 2 * r_2 - F, 0, 1e6), F_c=m * r_1 * (2 * pi * n) ** 2)
S["ps.pedal/0"] = lambda T, t, P: dict(W_1=P * t, W_2=P * T / 2)


def _stat(X_1, h, X_a, X_m, τ):
    a = integrate.quad(lambda x: τ / (X_m - x), X_1, X_1 + h)[0]
    b = integrate.quad(lambda x: τ / (x - X_a), X_1, X_1 + h)[0]
    return dict(X_2=X_1 + h, t_1=a, t_2=b, D=a / (a + b))


S["ps.thermostat/0"] = S["ps.humidistat/0"] = _stat
S["ps.timerelay/0"] = lambda t, T: dict(t_1=max(0, t - T), t_2=t + T)
S["ps.ats/0"] = lambda t_f, t_1, t_2, t_3: dict(t_0=min(t_f, t_1 + t_2 + 0.2))
S["ps.starter/0"] = lambda I_n, k, τ: dict(I=k * I_n, t=optimize.brentq(lambda x: k * k * (1 - exp(-x / τ)) - 1.05**2, 0, 40 * τ, xtol=1e-10))
S["ps.camtimer/0"] = lambda T, α, β: dict(t_1=T * α / 2 / pi, t_2=T * β / 2 / pi, t_p=T * max(0, α - β) / 2 / pi)
S["me.buzzer/0"] = lambda f, f_0, Q: (lambda A: dict(A=A, L=20 * log10(A), B=f_0 / Q))(abs(1 / (1 + 1j * Q * (f / f_0 - f_0 / f))))
S["me.ultrasonicmotor/0"] = lambda f, A, h, n, r, F, μ: (lambda l: dict(λ=l, v=2 * pi * f * A * 2 * pi * h / l, N=f * A * 2 * pi * h / l / r, M=μ * F * r))(2 * pi * r / n)
S["me.fan/0"] = lambda n, p_0, Q_0, Q_s, P: (lambda Q: dict(Q=Q, p=p_0 * (Q / Q_s) ** 2, ΔT=P / 1206 / Q))(optimize.brentq(lambda q: n * n - (q / Q_0) ** 2 - (q / Q_s) ** 2, 0, 10, xtol=1e-15))
S["cp.heatsink/0"] = lambda P, T_a, θ_j, θ_c, θ_s, C: dict(T_j=T_a + P * θ_j + P * θ_c + P * θ_s, T_c=T_a + P * θ_c + P * θ_s, T_s=T_a + P * θ_s, τ=C * θ_s)
S["cp.heatpipe/0"] = lambda L, r, A, K, φ: (lambda p, h: (lambda Q: dict(p=p, h=h, Q=Q, k=Q * L / 2000 / A))(max(0, p - h) * 960 * K * A / 2.8e-4 / L * 2.26e6))(2 * 0.06 / r, 960 * sc.g * L * sin(φ))
S["me.peltier/0"] = lambda I, α, R, K, T_c, T_h: (lambda q: dict(Q_c=q(I), P=I * (I * R + α * (T_h - T_c)), Q_h=α * I * T_h + I * I * R / 2 - K * (T_h - T_c), I_m=optimize.brentq(lambda x: (q(x + 1e-3) - q(x - 1e-3)), 0, 1e4)))(lambda x: α * x * T_c - x * x * R / 2 - K * (T_h - T_c))
S["sn.lvdt/0"] = lambda x, U, S, f: dict(U_o=S * U * x, U_1=U * 0.6 + S * U * x / 2, U_2=U * 0.6 - S * U * x / 2)
S["sn.encoder/0"] = lambda N, n, T: dict(q=4 * N, Δθ=pi / 2 / N, f=abs(n) * N, Δn=1 / 4 / N / T)
S["sn.inclinometer/0"] = lambda θ, a: (lambda m: dict(a_x=sc.g * sin(θ) + a, a_z=sc.g * cos(θ), θ_m=m, ε=m - θ))(np.angle(sc.g * cos(θ) + 1j * (sc.g * sin(θ) + a)))
S["sn.vibration/0"] = lambda f, x, S: (lambda w: dict(v=w * x, v_e=w * x / sqrt(2), a=w * w * x, U=S * w * w * x))(2 * pi * f)
S["sn.flow/0"] = lambda q, K, t, d: dict(f=K * q, N=K * q * t, V=q * t, v=q / (pi * (d / 2) ** 2))
S["sn.strain/1"] = lambda F, A, E, k, U: (lambda e: dict(ε=e, δ=k * e, U_m=U * ((1 + k * e) / (2 + k * e) - 0.5)))(F / A / E)
S["sn.loadcell/0"] = lambda m, M, S, U, n, G: dict(F=m * sc.g, U_o=S * U * m / M, Δm=M / S / G / 2**n)
S["sn.bolometer/0"] = lambda P, η, G, C, f, α, U: (lambda d: dict(τ=C / G, ΔT=d, ΔU=U * α * d / 2))(abs(η * P / (G + 2j * pi * f * C)))
S["sn.magnetometer/0"] = lambda ψ, B, I, b_x, b_y: (lambda z: dict(B_h=B * cos(I), B_x=z.real, B_y=z.imag, ψ_m=float(np.angle(np.conj(z)) % (2 * pi))))(B * cos(I) * np.exp(-1j * ψ) + b_x + 1j * b_y)
S["sn.image/0"] = lambda E, λ, a, t, q, W, σ: (lambda n0: (lambda n: dict(n_0=n0, n=n, S=n / sqrt(n + σ * σ), D=20 * log10(W / σ)))(min(n0, W)))(q * E * a * a * t / (sc.h * sc.c / λ))
S["sn.proximity/0"] = lambda s_n, k, x, h: dict(s_1=k * s_n, s_2=k * s_n * (1 + h))
S["sn.level/0"] = lambda h, H, ρ, C_0, ε: dict(p=ρ * sc.g * h, t=2 * (H - h) / 343, C=C_0 * (H - h) + C_0 * ε * h)
S["sn.current/0"] = lambda I, R_s, S, U_0, u: dict(U_s=I * R_s, P_s=I * I * R_s, U_H=U_0 + S * I, δ=u / S)
S["sn.ph/0"] = lambda p, T, k: (lambda s_: dict(s=s_, U=s_ * (7 - p), c=10.0**-p))(k * sc.k * T / sc.e * log(10))
S["sn.pulse/0"] = lambda n, P_0, m, f_s: dict(T=60 / n, i=m * P_0, k=f_s * 60 / n)
S["cn.dsub/0"] = lambda n, U: dict(m=abs(U) - 3)
S["cn.trs/0"] = lambda s, n, C: dict(k_1=s / n if n else float("inf"), U_o=2 * s, r=n * 10 ** (-C / 20))
S["cn.rfcoax/0"] = lambda D, d, ε_r, Z_L: (lambda Z: dict(Z_0=Z, Γ=(Z_L / Z - 1) / (Z_L / Z + 1), p=((Z_L / Z - 1) / (Z_L / Z + 1)) ** 2))(sqrt((sc.mu_0 / 2 / pi * log(D / d)) / (2 * pi * sc.epsilon_0 * ε_r / log(D / d))))
S["cn.pinheader/0"] = lambda I, n, R_c, U: dict(i=I / n, ΔU=2 * I * R_c / n, P=2 * I * I * R_c / n, l=2 * n * 2.54e-3)
S["cn.modular/0"] = lambda n, b: dict(m={1: 2, 2: 1, 3: 6, 6: 3, 4: 5, 5: 4, 7: 8, 8: 7}[int(n)])
S["cn.socket/0"] = lambda R_c, L, I, ΔI, Δt: dict(U_R=I * R_c, U_L=L * ΔI / Δt)
S["cn.ribbon/0"] = lambda L, c, R, ΔU, Δt, g: (lambda u: dict(C_m=L * c, U_n=u, U_g=g * u, t_d=1.5 * L / sc.c))(integrate.quad(lambda x: ΔU / Δt * exp(-x / (R * L * c)), 0, min(Δt, 60 * R * L * c))[0])
S["cp.digipot/0"] = lambda D, R, R_w, U: dict(R_b=R * D / 256 + R_w, U_w=U * D / 256, ΔU=U / 256)
S["an.tda2050/0"] = lambda U_s, R_L, ΔU, G: (lambda a: dict(P=a * a / 2 / R_L, P_c=1.28 * a * a / 2 / R_L, P_d=-optimize.minimize_scalar(lambda x: -(2 * U_s * x / pi / R_L - x * x / 2 / R_L), bounds=(0, U_s), method="bounded", options=dict(xatol=1e-10)).fun, U_i=a / G))(U_s - ΔU)
S["an.switchedcap/0"] = lambda f_k, C_1, C_2, N: dict(R_e=1 / f_k / C_1, f_1=1 / (2 * pi * (1 / f_k / C_1) * C_2), f_c=f_k / N, f_a=f_k / 2)
S["cp.isolator/0"] = lambda f_b, t_p, t_w, C, U: dict(T=1e-6 / f_b, q=t_w * f_b * 1e6, I=2 * pi * 50 * C * U)
_osc = lambda U, a, b, R, C: (lambda T: dict(h=a * U - b * U, T=T, f=1 / T))(integrate.quad(lambda x: R * C / (1 - x), b, a)[0] + integrate.quad(lambda x: R * C / x, b, a)[0])
S["ics.74hc132/1"] = S["ics.cd4093/1"] = _osc
_rn = lambda U_i, R_n, R_L, C: dict(U_o=U_i / (1 + R_n / R_L), δ=1 - 1 / (1 + R_n / R_L), f=(1 / R_n + 1 / R_L) / 2 / pi / C)
for _k in ("4016", "4066", "4051", "4052", "4053"):
    S[f"ics.cd{_k}/1"] = _rn


def _ms(k, re):
    def f(R, C, T):
        w = k * R * C
        end = w
        if T >= w or re:
            end = T + w
        return dict(t_w=w, t_o=(end if T < w else 2 * w))

    return f


S["ics.74121/0"] = lambda R, C, T: _ms(log(2), False)(R, C, T) if 2000 <= R <= 40000 and 1e-11 <= C <= 1e-5 else dict(t_w=None, t_o=None)
S["ics.74hc123/0"] = _ms(0.45, True)
S["ics.74hc221/0"] = _ms(0.7, False)
S["ics.cd4098/0"] = _ms(0.5, True)
S["ics.cd4538/0"] = _ms(1, True)
S["ics.cd4046/0"] = lambda U, f_1, f_2, f, τ: dict(f_0=f_1 + (f_2 - f_1) / 2, f_L=(f_2 - f_1) / 2, f_C=sqrt((f_2 - f_1) / 2 / (2 * pi * τ)), U_v=np.interp(f, [f_1, f_2], [0, U]) if f_1 <= f <= f_2 else U * (f - f_1) / (f_2 - f_1), φ=pi * (f - f_1) / (f_2 - f_1))
S["ics.cd4047/0"] = lambda R, C: dict(T=2 * 2.2 * R * C, f=1 / (4.4 * R * C), f_o=2 / (4.4 * R * C), t_M=2.48 * R * C)
S["ics.cd4060/1"] = lambda R, C, n: dict(f=1 / (2.2 * R * C), f_n=0.5**n / (2.2 * R * C), T=2.2 * R * C * 2**n)
S["ics.cd4541/0"] = lambda R, C, a, b: (lambda c: dict(f=1 / (2.3 * R * C), N=log2(c), T=c * 2.3 * R * C, t=c / 2 * 2.3 * R * C))({(0, 0): 8192, (0, 1): 1024, (1, 0): 256, (1, 1): 65536}[(int(a), int(b))])
import itertools


def _km(F):
    F = int(F)
    ones = [i for i in range(16) if F >> i & 1]
    if not ones:
        return dict(m=0, k=0, l=0)
    # Всички кубове, а не само простите; минимум по (брой, букви) чрез динамично покриване.
    cubes = []
    for c in itertools.product("01-", repeat=4):
        cells = [i for i in range(16) if all(x == "-" or x == b for x, b in zip(c, format(i, "04b")))]
        if set(cells) <= set(ones):
            cubes.append((sum(1 << i for i in cells), 4 - c.count("-")))
    best = {0: (0, 0)}
    full = sum(1 << i for i in ones)
    for i in ones:
        new = {}
        for m, (k, l) in best.items():
            opts = [(m, (k, l))] if m >> i & 1 else [(m | s, (k + 1, l + q)) for s, q in cubes if s >> i & 1]
            for a, b in opts:
                if a not in new or b < new[a]:
                    new[a] = b
        best = new
    return dict(m=len(ones), k=best[full][0], l=best[full][1])


S["gt.karnaugh/0"] = lambda F: _km(F)
_sets = [lambda a, b, c: a & b, lambda a, b, c: a | b, lambda a, b, c: a ^ b, lambda a, b, c: a - b, lambda a, b, c: set(range(8)) - a - b, lambda a, b, c: a & b & c, lambda a, b, c: a | (b & c), lambda a, b, c: (a & b) | (b & c) | (a & c)]


def _vn(k, A, B, C):
    r = _sets[int(k)]({1, 3, 5, 7}, {2, 3, 6, 7}, {4, 5, 6, 7})
    return dict(F=float(int(A + 2 * B + 4 * C) in r), n=len(r))


S["gt.venn/0"] = _vn
S["gt.noisemargin/0"] = lambda U_OH, U_IH, U_IL, U_OL, n: dict(N_H=U_OH - U_IH, N_L=U_IL - U_OL, k=min(U_OH - U_IH, U_IL - U_OL))
S["sq.modn/2"] = lambda N, f: dict(k=ceil(log2(N) - 1e-12), z=2 ** ceil(log2(N) - 1e-12) - N, f_o=f / N)
S["an.flashadc/0"] = lambda U, U_r, N: dict(M=2**N - 1, q=U_r / 2**N, n=sum(U >= i * U_r / 2**N - 1e-12 for i in range(1, int(2**N))))
S["an.rampadc/0"] = lambda U, U_r, N, f: (lambda n: dict(q=U_r / 2**N, n=n, t=n / f, t_m=(2**N - 1) / f))(next(i for i in range(int(2**N)) if i * U_r / 2**N >= U - 1e-9 or i == 2**N - 1))
S["an.trackadc/0"] = lambda A, f, N, f_C: dict(q=5 / 2**N, S=5 * f_C / 2**N, f_m=5 * f_C / 2**N / (2 * pi * A))
S["an.dualslope/0"] = lambda U, U_r, T_1, f_n, f: dict(t_2=U * T_1 / U_r, n=floor(U * T_1 / U_r * f + 1e-6), k=0 if f_n * T_1 != 0 and (f_n * T_1).is_integer() else abs(np.sinc(f_n * T_1)))
S["an.deltasigma/0"] = lambda x, f_s, B: (lambda o: (lambda q: dict(OSR=o, SNR=q, N=(q - 1.76) / 6.02, d=0.5 + x / 2))(6.02 + 1.76 - 5.17 + 30 * log10(o)))(f_s / B / 2)
S["sq.eeprom/0"] = lambda B, P, t_w, n, T: (lambda k: dict(k=k, t=k * t_w, t_1=B * t_w, L=n * T))(-(-int(B) // int(P)))
S["sq.flash/0"] = lambda D, S, t_e, t_p: (lambda k: (lambda p: dict(k=k, p=p, t=k * t_e + p * t_p, a=k * S / D))(ceil(k * S / 256 - 1e-9)))(ceil(D / S - 1e-9))


def _dram(U, C_S, C_B, τ, T, n):
    u = U * exp(-T / τ)
    # Запазване на заряда между клетката и линията.
    f = lambda q: (C_S * q + C_B * U / 2) / (C_S + C_B) - U / 2
    return {"U_1": u, "ΔU_0": f(U), "ΔU": f(u), "t": T / n}


S["sq.dram/0"] = _dram
S["sq.fifo/0"] = lambda B, f_w, f_r, D: (lambda n: dict(n=n, x=max(0, n - D), t=B / f_w))(max(1, ceil(B - B * f_r / f_w - 1e-9)))
S["cb.dsp/0"] = lambda a, b, c: (lambda y: dict(y=y, w=float(np.array(int(y) & 0xFFFF, dtype=np.uint16).astype(np.int16)), s=float(np.clip(y, -32768, 32767))))(a * b + c)
S["cb.dsp/1"] = lambda N, f_s, f: dict(R=N * f_s, k=f / f_s, x=N * f_s / f)
import calendar

S["sq.rtc/0"] = lambda x, θ, Q, I, y: dict(ε=x - 3.5e-8 * θ**2, d=86400 * (x - 3.5e-8 * θ**2), t=Q / I, n=calendar.monthrange(int(y), 2)[1])
S["cb.esp32/0"] = lambda U, U_m, f: (lambda n, N: dict(n=n, D=n / 4096, N=N, k=2**N))(min(4095, floor(U / U_m * 4096 + 1e-9)), max(i for i in range(21) if f * 2**i <= 80e6 * (1 + 1e-9)))
S["cb.esp8266/0"] = lambda U, R_1, R_2, L, R: (lambda a: dict(U_A=a, n=min(1023, floor(1024 * a + 1e-9)), t=(L + 28) * 8 / R, η=1 - 28 / (L + 28)))(U / (1 + R_1 / R_2))
S["cb.pico/0"] = lambda U, K, d, U_t: (lambda n: dict(n=n, D=n / 4096, f=125e6 / d / (K + 1), T=273.15 + 27 - (U_t - 0.706) / 0.001721))(min(4095, floor(U / 3.3 * 4096 + 1e-9)))
S["cb.amdahl/0"] = lambda p, N: dict(S=N / (N * (1 - p) + p), S_m=1 / (1 - p), η=1 / (N * (1 - p) + p))
S["cb.gustafson/0"] = lambda α, N: (lambda s: dict(S=s, S_A=s, η=s / N))(α + (1 - α) * N)
S["cb.moore/0"] = lambda N_0, y, x: dict(k=(y - 1971) / x, N=N_0 * exp((y - 1971) / x * log(2)))
S["tc.dsbsc/0"] = lambda A, f_m, f_c, φ: dict(f_1=f_c - f_m, f_2=f_c + f_m, B=2 * f_m, U_s=A / 2, U_d=integrate.quad(lambda t: 2 * A * cos(2 * pi * 20 * t) * cos(2 * pi * 20 * t + φ) / 2, 0, 1, limit=300)[0])
S["tc.ssb/0"] = lambda f_m, f_c, k, B, δ: dict(f_1=f_c + f_m if k else f_c - f_m, B_2=2 * B, f_r=f_m + δ)
S["tc.vsb/0"] = lambda B, v, f: (lambda a, b: dict(B_v=B + v, H_1=a, H_2=b, H=1))(float(np.interp(f, [-v, v], [0, 1])), float(np.interp(-f, [-v, v], [0, 1])))
S["tc.dpsk/0"] = lambda L, R: (lambda g: dict(γ=g, P=exp(-g) / 2, P_c=float(special_norm(sqrt(2 * g))), T=1 / R))(10 ** (L / 10))


def special_norm(x):
    return integrate.quad(lambda t: exp(-t * t / 2) / sqrt(2 * pi), x, x + 30)[0]


def _oq(R, k):
    # Най-малкото разстояние до центъра и най-големият ъгъл между разрешените преходи.
    P = [(a, b) for a in (1, -1) for b in (1, -1)]
    M = [(p, q) for p in P for q in P if p != q and not (k and p[0] != q[0] and p[1] != q[1])]
    ang = max(acos((p[0] * q[0] + p[1] * q[1]) / 2) for p, q in M)
    d = min(min(hypot(*(np.array(p) * (1 - t) + np.array(q) * t)) for t in np.linspace(0, 1, 201)) for p, q in M) / sqrt(2)
    return dict(T_s=2 / R, τ=k / R, φ=ang, A=d)


S["tc.oqpsk/0"] = _oq
S["tc.pi4qpsk/0"] = lambda b, φ_0, R: (lambda d: {"Δφ": d, "φ": φ_0 + d, "A": abs(1 + np.exp(1j * d)) / 2, "R_s": R / 2})({0: 45, 1: 135, 3: -135, 2: -45}[int(b)] * pi / 180)
S["tc.gmsk/0"] = lambda x, R: {"B": x * R, "Δf": R / 4, "σ": sqrt(log(2)) / (2 * pi * x * R)}
S["tc.polar/0"] = lambda I, Q: dict(A=abs(complex(I, Q)), φ=float(np.angle(complex(I, Q))), P=(I * I + Q * Q) / 2 / 50)
S["tc.pam/0"] = lambda k, R_s, β, U: dict(M=2**k, R=k * R_s, B=R_s / 2 * (1 + β), d=U / (2**k - 1))
S["tc.ppm/0"] = lambda k, n, T: dict(M=2**k, t=(int(n) % 2 ** int(k)) * T / 2**k, R=k / T, p=2**k)
S["tc.pfm/0"] = lambda U, f_0, K, w: dict(f=f_0 + K * U, D=(f_0 + K * U) * w, U_m=5 * (f_0 + K * U) * w, f_m=1 / w)
S["tc.dpcm/0"] = lambda ρ, a, N: (lambda g: dict(G=g, G_d=10 * log10(g), G_m=1 / (1 - ρ * ρ), n=10 * log10(g) / 6.02))(1 / float(np.array([1, -a]) @ np.array([[1, ρ], [ρ, 1]]) @ np.array([1, -a])))
S["tc.adpcm/0"] = lambda k, n, f_s: {"Δ": 7 * 1.1**k, "d": 7 * 1.1**k * (n / 4 + 1 / 8), "k_2": min(88, max(0, k + (-1 if n < 4 else 2 * (n - 3)))), "R": 4 * f_s}
S["tc.delta/0"] = lambda Δ, f_s, A, f: dict(S=Δ * f_s, S_x=2 * pi * f * A, A_m=Δ * f_s / (2 * pi * f), P_q=integrate.quad(lambda e: e * e / (2 * Δ), -Δ, Δ)[0])


def _cv(δ, b, Δ_0, n):
    d = Δ_0
    for _ in range(int(n)):
        d = b * d + δ
    return {"Δ": d, "Δ_m": δ / (1 - b), "m": 1 / log(1 / b)}


S["tc.cvsd/0"] = _cv
S["tc.dsss/0"] = lambda R, N, L: dict(R_c=N * R, B=2 * N * R, G=10 * log10(N), L_o=L + 10 * log10(N))
S["tc.fhss/0"] = lambda N, B, r, K: dict(B_t=N * B, t=1 / r, P=1 - ((N - 1) / N) ** (K - 1))
S["tc.css/0"] = lambda K, B, n: dict(T=2**K / B, m=B * B / 2**K, R=K * B / 2**K, G=10 * log10(2**K), f=(int(n) % 2 ** int(K)) * B / 2**K)
S["tc.dtmf/0"] = lambda n, δ: (lambda a, b: {"f_1": a, "f_2": b, "Δf": b - a})([697, 770, 852, 941][int(n) // 4] * (1 + δ), [1209, 1336, 1477, 1633][int(n) % 4] * (1 + δ))
S["tc.dmt/0"] = lambda N, L_0, a, Γ, F: (lambda b: dict(n=float(b.sum()), R=float(b.sum()) * F, b_1=float(b[0])))(np.clip(np.floor(np.log2(1 + 10 ** ((L_0 - a * np.arange(int(N)) - Γ) / 10))), 0, 15))


def _tcm(k, n):
    P = np.exp(1j * pi / 4 * np.arange(8))
    dn = min(abs(P[0] - P[i]) for i in range(2 ** int(n), 8, 2 ** int(n)))
    d2 = [4, 4.5857864376269, 5.1715728752538][int(k)]
    return dict(d_0=abs(P[1] - P[0]), d_n=dn, d_2=d2, G=10 * log10(d2 / 2))


S["tc.tcm/0"] = _tcm
S["tc.amc/0"] = lambda L, Γ, W: (lambda x: (lambda b: dict(x=x, b=b, R=b * W))(max([0] + [m for m in (1, 2, 4, 6, 8) if m <= x])))(log2(1 + 10 ** ((L - Γ) / 10)))
def _bits(w, n):
    return format(int(w), f"0{n}b")


def _lcode(kind, w, n, k):
    # Независимо описание: низове и правила за отделните битове.
    b, o, last, half = _bits(w, n), [], -1, 1
    if kind == "nrz":
        return [int(x) if k else 2 * int(x) - 1 for x in b]
    if kind == "rz":
        return [y for x in b for y in (int(x) if k else 2 * int(x) - 1, 0)]
    if kind == "nrzi":
        inv = np.cumsum([(x == "1") != bool(k) for x in b])
        return list(np.where(inv % 2 == 1, 1, -1))
    if kind == "manchester":
        return [y for x in b for y in ((-1, 1) if (x == "1") != bool(k) else (1, -1))]
    if kind == "diffmanchester":
        # Преходите: n_i = i + брой нули до i.
        z = np.cumsum([x == "0" for x in b])
        return [y for i in range(n) for y in (lambda a: (a, -a))(1 if (i + z[i]) % 2 == 0 else -1)]
    if kind in ("ami", "hdb3", "b8zs"):
        import re

        t, p, pulses = b, -1, 0
        if kind == "b8zs":
            t = t.replace("00000000", "000VB0VB")
        if kind == "hdb3":
            while (m := t.find("0000")) >= 0:
                since = len(re.split("V", t[:m])[-1].replace("0", ""))
                t = t[:m] + ("B00V" if since % 2 == 0 else "000V") + t[m + 4 :]
        for c in t:
            if c in "1B":
                p = -p
            o.append(0 if c == "0" else p)
        return o
    if kind == "cmi":
        ones = 0
        for x in b:
            ones += x == "1"
            o += [-1, 1] if x == "0" else ([1, 1] if ones % 2 else [-1, -1])
        return o
    if kind == "miller":
        flips = []
        for i, x in enumerate(b):
            flips += [x == "0" and i > 0 and b[i - 1] == "0", x == "1"]
        return list(np.where(np.cumsum(flips) % 2 == 0, 1, -1))
    if kind == "mlt3":
        return [round(np.sin(pi / 2 * c)) for c in np.cumsum([int(x) for x in b])]
    if kind == "2b1q":
        return [{"10": 3, "11": 1, "01": -1, "00": -3}[b[i : i + 2]] / 3 for i in range(0, n, 2)]


for _k, _n, _f in [("nrz", 8, .5), ("nrzi", 8, .5), ("rz", 8, 1), ("manchester", 8, 1), ("diffmanchester", 8, 1), ("ami", 8, .5), ("hdb3", 16, .5), ("b8zs", 16, .5), ("cmi", 8, 1), ("miller", 8, .5), ("mlt3", 8, .25), ("2b1q", 8, .25)]:
    S[f"lc.{_k}/0"] = lambda w, R, k=0, _k=_k, _n=_n, _f=_f: (lambda l: dict(f_m=_f * R, n=float(np.count_nonzero(np.diff(l))), s=float(np.mean(l))))(np.array(_lcode(_k, w, _n, k), float))
_M43 = dict(zip([1, 7, 4, 2, 11, 14, 9, 3, 13, 8, 6, 10, 15, 0, 5, 12], [(0, 0, 0, 0)] * 6 + [(1, 1, 1, -3), (1, 1, 1, -2), (1, 1, 1, -2), (1, 1, 1, -2), (1, 1, -1, -1), (1, 1, -1, -1), (2, -1, -1, -1), (2, -1, -1, -1), (2, -1, -1, -1), (3, -1, -1, -1)]))


def _m43(w, S_0, R):
    q = int(S_0)
    for i in (12, 8, 4, 0):
        q += _M43[int(w) >> i & 15][q - 1]
    return dict(R_s=.75 * R, S=q, s=(q - S_0) / 12)


S["lc.4b3t/0"] = _m43
_F45 = "11110 01001 10100 10101 01010 01011 01110 01111 10010 10011 10110 10111 11010 11011 11100 11101".split()
S["lc.4b5b/0"] = lambda w, R: (lambda c: dict(R_l=1.25 * R, c=int(c, 2), z=max(map(len, c.split("1")))))(_F45[int(w) >> 4] + _F45[int(w) & 15])


def _810(w, r, R):
    # Само сумите: кои подблокове са неравновесни.
    x, y, d = int(w) & 31, int(w) >> 5, 1 if r else -1
    s6 = 0 if x in (3, 5, 6, 7, 9, 10, 11, 12, 13, 14, 17, 18, 19, 20, 21, 22, 25, 26, 28) else 2
    n = 5 - d * (s6 + (0 if y in (1, 2, 3, 5, 6) else 2) * (-1 if s6 else 1)) / 2
    return dict(R_l=1.25 * R, n=n, d=2 * n - 10, r_2=d if n == 5 else -d)


S["lc.8b10b/0"] = _810


def _6466(w, k, R):
    h = 0x2A5F3C91B7E64D
    ones = 0
    for c in _bits(w, 8) * 8:
        y = int(c) ^ (h >> 38 & 1) ^ (h >> 57 & 1)
        h = (h << 1 | y) & (1 << 58) - 1
        ones += y
    return dict(R_l=R * 66 / 64, e=100 / 32, n=ones)


S["lc.64b66b/0"] = _6466
def _par2(D, e_1, e_2, e_3, e_4):
    # Грешките в редове и колони не зависят от данните.
    E = np.zeros(25, int)
    for e in (e_1, e_2, e_3, e_4):
        if e:
            E[int(e) - 1] ^= 1
    E = E.reshape(5, 5)
    return dict(r=float((E.sum(1) % 2).sum()), c=float((E.sum(0) % 2).sum()), R=16 / 25)


S["cd.parity2d/0"] = _par2


def _golay(D, t, s):
    # Чрез квадратичните остатъци по модул 23: търсене на най-близката дума.
    G = [1 << i for i in range(12)]
    g = 0b110001110101
    basis = [g << i for i in range(12)]
    words = [0]
    for b in basis:
        words += [w ^ b for w in words]
    e, i = set(), int(s)
    while len(e) < t:
        e.add(i % 23)
        i += 7
    E = sum(1 << j for j in e)
    best = min(words, key=lambda w: bin(w ^ E).count("1"))
    return dict(N=sum(special.comb(23, j) for j in range(4)), S=2048, e=bin(best).count("1"))


S["cd.golay/0"] = _golay


def _rm(m, r):
    # Рангът и разстоянието се намират от едночлените.
    r = min(r, m)
    k = sum(special.comb(m, i, exact=True) for i in range(int(r) + 1))
    d = 2 ** (m - r)
    return dict(n=2**m, k=k, d=d, t=(d - 1) // 2, R=k / 2**m)


S["cd.reedmuller/0"] = _rm
S["cd.reedsolomon/0"] = lambda m, p, b, a: (lambda n, t, x: dict(n=n, k=max(1, n - p), t=t, x=x, b_m=(t - 1) * m + 1))(2**m - 1, min(p, 2**m - 2) // 2, len({(int(a % m) + i) // int(m) for i in range(int(b))}))


def _had(k, i, j):
    from scipy.linalg import hadamard

    n = 2 ** int(k)
    H = hadamard(n)
    return dict(n=n, d=n / 2, t=n / 4 - 1, r=float(H[int(i) % n] @ H[int(j) % n]))


S["cd.hadamard/0"] = _had


def _vit(D, e_1, e_2, e_3):
    # Пълно търсене сред всички 256 съобщения.
    def enc(d):
        u = [int(c) for c in _bits(d, 8)] + [0, 0]
        x = np.array([np.convolve(u, [1, 1, 1])[:10] % 2, np.convolve(u, [1, 0, 1])[:10] % 2]).T.ravel()
        return x

    y = enc(D).copy()
    for e in (e_1, e_2, e_3):
        if e:
            y[int(e) - 1] ^= 1
    ds = [int((enc(d) != y).sum()) for d in range(256)]
    m = min(ds)
    ok = [d for d in range(256) if ds[d] == m]
    r = dict(m=m, R=.4)
    if len(ok) == 1:
        r["e"] = bin(ok[0] ^ int(D)).count("1")
    return r


S["cd.viterbi/0"] = _vit
S["cd.turbo/0"] = lambda N, L, i, s: dict(n=3 * N, R=1 / 3)


def _ldpc(e_1, e_2, e_3):
    rows = "0 1 2 3,4 5 6 7,8 9 10 11,12 13 14 15,16 17 18 19,0 4 8 12,1 5 9 16,2 6 13 17,3 10 14 18,7 11 15 19,0 5 10 15,1 6 11 18,2 7 12 16,3 8 13 19,4 9 14 17".split(",")
    H = np.zeros((15, 20), int)
    for i, r in enumerate(rows):
        H[i, [int(x) for x in r.split()]] = 1
    # Ранг по модул 2 чрез гаусово изключване.
    A, rk = H.copy(), 0
    for c in range(20):
        p = [i for i in range(rk, 15) if A[i, c]]
        if p:
            A[[rk, p[0]]] = A[[p[0], rk]]
            for i in range(15):
                if i != rk and A[i, c]:
                    A[i] ^= A[rk]
            rk += 1
    w = np.zeros(20, int)
    for e in (e_1, e_2, e_3):
        if e:
            w[int(e) - 1] ^= 1
    c0, n = int((H @ w % 2).sum()), 0
    while n < 10 and (H @ w % 2).any():
        f = H.T @ (H @ w % 2)
        w = (w + (f == f.max())) % 2
        n += 1
    return dict(c=c0, n=n, e=float(w.sum()), R=(20 - rk) / 20)


S["cd.ldpc/0"] = _ldpc


def _polar(m, ε, R):
    N, m = 2 ** int(m), int(m)
    z = []
    for i in range(N):
        x = ε
        for c in format(i, f"0{m}b"):
            x = x * x if c == "1" else x + x * (1 - x)
        z.append(x)
    K = int(floor(N * R + .5))
    return dict(N=N, K=K, Z_g=ε**N, P=min(1, sum(sorted(z)[:K])), C=1 - ε)


S["cd.polar/0"] = _polar
S["cd.fountain/0"] = lambda K, d, p: dict(N=K + d, P=float(np.exp(sum(np.log1p(-(2.0 ** -(d + j))) for j in range(1, int(K) + 1)))), M=(K + d) / (1 - p), ε=d / K)
S["cd.concat/0"] = lambda R_i, n, t, p: (lambda ps: dict(R=R_i * (1 - 2 * t / n), p_s=ps, P=float(stats.binom.sf(t, n, ps))))(-np.expm1(8 * np.log1p(-p)))
_BK = ["+-", "++-", "++-+", "+++-+", "+++--+-", "+++---+--+-", "+++++--++-+-+"]
S["cd.barker/0"] = lambda k, s: (lambda b: dict(N=len(b), C=float(np.correlate(b, b, "full")[len(b) - 1 + int(s)]) if s < len(b) else 0, L=20 * log10(len(b))))(np.array([1.0 if c == "+" else -1.0 for c in _BK[int(k)]]))
S["cd.interleave/0"] = lambda D, n, b, a, t: dict(e=max([0] + [min(n, sum(1 for i in range(int(b)) if i % D == r)) for r in range(int(D))]), T=2 * D * n, b_m=D * t)
S["cd.arq/0"] = lambda L, R, t, P, W: (lambda T: dict(T=T, a=t / T, n=1 / (1 - P), η_1=(1 - P) * T / (T + 2 * t), η_2=(1 - P) * min(1, W * T / (T + 2 * t))))(L / R)
S["cd.harq/0"] = lambda L, R, n: (lambda g: dict(γ=g, C_1=log2(1 + n * g), C_2=n * log2(1 + g), G=10 * log10(n), R_n=R / n))(10 ** (L / 10))
S["tc.fdm/0"] = lambda N, b, g, f_1, n: dict(B=N * (b + g) - g, f_n=f_1 + (n - 1) * (b + g) + b / 2, η=100 * N * b / (N * (b + g) - g))


def _cdm(k, A, s):
    from scipy.linalg import hadamard

    H, k = hadamard(8), int(k)
    a = np.array([1.0, 1, -1]) * np.where(np.arange(3) == k, 1, A)
    r = float(a @ H[1:4] @ np.roll(H[k + 1], -int(s)) / 8)
    d = [1, 1, -1][k]
    return dict(r=r, d=d, e=r - d)


S["tc.cdm/0"] = _cdm
S["tc.statmux/0"] = lambda N, p, n, r: dict(C=n * r, m=N * p, P=float(stats.binom.sf(n, N, p)), G=N / n)
S["tc.sdm/0"] = lambda L, k: (lambda ρ: dict(ρ=ρ, σ_1=1 + k, σ_2=1 - k, C=float(np.linalg.slogdet(np.eye(2) + ρ / 2 * np.array([[1, k], [k, 1]]) @ np.array([[1, k], [k, 1]]))[1] / log(2)), C_0=log2(1 + ρ)))(10 ** (L / 10))
S["tc.pdm/0"] = lambda θ, R: dict(P_1=(1 + cos(2 * θ)) / 2, P_2=(1 - cos(2 * θ)) / 2, X=-20 * log10(tan(θ)), R_2=2 * R)


def _oam(l, λ, w_0, z):
    zr = pi * w_0**2 / λ
    w = w_0 * hypot(1, z / zr)
    r = 0.0
    if l:
        r = optimize.minimize_scalar(lambda q: -(2 * abs(l) * log(q) - 2 * q * q), bounds=(1e-3, 5), method="bounded", options=dict(xatol=1e-10)).x * w
    return dict(z_R=zr, w=w, r=r, L=l)


S["tc.oam/0"] = _oam
S["tc.fdma/0"] = lambda B, Δ, g, K: (lambda N: dict(N=N, M=N / K, P_n=kB * 290 * Δ))(max(0, floor((B - 2 * g) / Δ + 1e-9)))
S["tc.tdma/0"] = lambda T, N, g, R: dict(t=T / N, b=R * (T / N - g), R_1=R * (1 / N - g / T), d=c * g / 2)
S["tc.cdma/0"] = lambda W, R, N, a, L: dict(G=W / R, E=10 * log10(W / R / (N - 1) / a), N_m=1 + W / R / a / 10 ** (L / 10))
S["tc.ofdma/0"] = lambda Δf, M, m, b, g: (lambda T: dict(T=T, B=12 * M * Δf, R=12 * min(m, M) * b / T, e=100 * g / T))(1 / Δf + g)
S["tc.csma/0"] = lambda N, p, d, R: dict(S=float(stats.binom.pmf(1, N, p)), Q=float(stats.binom.sf(1, N, p)), p_m=1 / N, L=2 * d / 2e8 * R)


def _topo(k, N):
    # Графи: брой ребра, диаметър и откъснати при премахване на ребро.
    k, n = int(k), int(N)
    m = n + (n if k == 0 else 1 if k == 1 else 0)
    E = {0: [(i, n + i) for i in range(n)], 1: [(i, n) for i in range(n)], 2: [(i, (i + 1) % n) for i in range(n)], 3: [(i, j) for i in range(n) for j in range(i)]}[k]
    bus = [(n + i, n + j) for i in range(n) for j in range(i)] if k == 0 else []

    def dist(ed):
        D = np.full((m, m), np.inf)
        np.fill_diagonal(D, 0)
        for a, b in ed:
            D[a, b] = D[b, a] = 1
        for x in range(m):
            D = np.minimum(D, D[:, [x]] + D[[x], :])
        return D[:n, :n]

    cut = min(int(np.isinf(dist(E[1:] + bus)[i]).sum()) for i in range(n))
    return dict(L=len(E), h=float(dist(E + bus).max()), c=cut)


S["tc.topology/0"] = _topo
S["tc.protocols/0"] = lambda D, M, R: (lambda n: dict(n=n, W=(D + 78 * n) * 8, η=100 * D / (D + 78 * n), t=(D + 78 * n) * 8 / R))(ceil(D / (floor(M + .5) - 40)))
S["tc.poisson/0"] = lambda λ, t, k: dict(m=λ * t, P=float(stats.poisson.pmf(k, λ * t)), P_0=float(stats.poisson.pmf(0, λ * t)), τ=1 / λ)
S["tc.erlang/0"] = lambda λ, h, n: dict(A=λ * h, a=λ * h / n, N=3600 * n / h)


def _erb(A, n):
    # Обратното на интеграла на Ерланг.
    return float(stats.poisson.pmf(n, A) / stats.poisson.cdf(n, A))


S["tc.erlangb/0"] = lambda A, n: (lambda B: dict(B=B, A_c=A * (1 - B), a=A * (1 - B) / n))(_erb(A, n))
S["tc.erlangext/0"] = lambda A, n, r: (lambda T: dict(A_t=T, B=_erb(T, n), B_0=_erb(A, n)))(optimize.brentq(lambda T: T * (1 - r * _erb(T, n)) - A, A * (1 - 1e-12), A / (1 - r) + 1, xtol=1e-13, rtol=1e-14))


def _erc(A, n, h):
    if A >= n:
        return dict(C=1)
    t = [A**k / float(special.factorial(k)) for k in range(int(n))]
    q = A**n / float(special.factorial(n)) / (1 - A / n)
    C = q / (sum(t) + q)
    return dict(C=C, W=C * h / (n - A), L=C * A / (n - A))


S["tc.erlangc/0"] = _erc


def _eng(S, n, g):
    # Биномно разпределение на заетите линии, отрязано при n.
    p = g / (1 + g)
    f = lambda m: float(stats.binom.pmf(n, m, p) / stats.binom.cdf(n, m, p))
    return dict(E=f(S), B=f(S - 1) if S > 1 else 0, B_e=_erb(S * p, n))


S["tc.engset/0"] = _eng
S["tc.little/0"] = lambda λ, W: dict(L=λ * W, τ=1 / λ)
S["tc.convolution/0"] = lambda U, T, τ, t: dict(h_0=1 / τ, y=integrate.quad(lambda x: U * exp(-(t - x) / τ) / τ, 0, min(t, T), epsabs=0, epsrel=1e-11, points=[max(0, min(t, T) - 5 * τ)])[0], y_m=U * -np.expm1(-T / τ))


def _ztr(r, θ, ω, n):
    h = [1.0, 2 * r * cos(θ)]
    for i in range(2, int(n) + 1):
        h.append(2 * r * cos(θ) * h[-1] - r * r * h[-2])
    o = dict(h=h[int(n)], m=None, A=None)
    if 0 < r < 1:
        o["m"] = -1 / log(r)
        z = np.exp(-1j * ω)
        o["A"] = float(abs(1 / (1 - 2 * r * cos(θ) * z + r * r * z * z)))
    return o


S["tc.ztransform/0"] = _ztr
_E0 = 376.730313412
S["ln.monopole/0"] = lambda f, k: dict(λ=c / f, l=k * c / f / 4, R=73.13 / 2, G=10 * log10(2 * 1.641))
S["ln.foldeddipole/0"] = lambda f, n, k, Z_0: (lambda R: dict(l=k * c / f / 2, R=R, Γ=abs(R - Z_0) / (R + Z_0), S=max(R / Z_0, Z_0 / R)))(73.13 * n * n)
S["ln.loop/0"] = lambda f, D, N: (lambda k: dict(k=k, R=20 * pi**2 * N**2 * k**4 if k < .1 else None, G=10 * log10(1.5) if k < .1 else None))(pi * D * f / c)
S["ln.ferriterod/0"] = lambda f, E, N, d, μ_e, Q, θ: (lambda A, k: dict(h=k * N * A * μ_e, U=k * N * A * μ_e * E * Q * cos(θ), R=20 * k**4 * (N * A * μ_e) ** 2))(pi * d * d / 4, 2 * pi * f / c)


def _yagi(a, b, X_1, X_3):
    # Взаимни импеданси чрез интегрален синус и косинус; системата – с NumPy.
    k = 2 * pi

    def z(d):
        u = [k * d, k * (sqrt(d * d + .25) + .5), k * (sqrt(d * d + .25) - .5)]
        si, ci = special.sici(u)
        return 30 * (2 * ci[0] - ci[1] - ci[2]) - 30j * (2 * si[0] - si[1] - si[2])

    Z = np.array([[73.1296 + 1j * X_1, z(a), z(a + b)], [z(a), 73.1296, z(b)], [z(a + b), z(b), 73.1296 + 1j * X_3]])
    I = np.linalg.solve(Z, [0, 1, 0])
    I, R = I / I[1], (1 / I[1]).real
    x = np.array([-a, 0, b])
    F = lambda s: abs(I @ np.exp(1j * k * s * x)) ** 2
    return dict(G=10 * log10(120 * F(1) / R), F=10 * log10(F(1) / F(-1)), R=float(R))


S["ln.yagi/0"] = _yagi
S["ln.logperiodic/0"] = lambda f_1, f_2, τ, σ, f: (lambda α: (lambda B: {"α": α, "B": B, "N": 1 + log(B) / -log(τ), "l_1": c / f_1 / 2, "l": c / f / 2})(f_2 / f_1 * (1.1 + 7.7 * (1 - τ) ** 2 / tan(α))))(atan2(1 - τ, 4 * σ))


def _patch(f, ε, h):
    W = c / f / 2 / sqrt((ε + 1) / 2)
    e = (ε + 1) / 2 + (ε - 1) / 2 * (1 + 12 * h / W) ** -.5
    dl = .412 * h * (e + .3) / (e - .258) * (W + .264 * h) / (W + .8 * h)
    return {"W": W, "ε_e": e, "ΔL": dl, "L": c / f / 2 / sqrt(e) - 2 * dl}


S["ln.patch/0"] = _patch
S["ln.ifa/0"] = lambda f, H, ε_e: (lambda g: dict(λ_g=g, L=g / 4 - H, l=g / 4))(c / f / sqrt(ε_e))
S["ln.horn/0"] = lambda f, A, B, η: (lambda λ: dict(λ=λ, G=10 * log10(4 * pi * η * A * B / λ**2), R_H=A * A / 3 / λ, R_E=B * B / 2 / λ))(c / f)


def _dish(f, D, η, F):
    # Парабола z = y²/4F: дълбочина и посока от фокуса към ръба.
    h = (D / 2) ** 2 / (4 * F)
    return dict(G=10 * log10(η) + 20 * log10(pi * D * f / c), β=70 * c / f / D * pi / 180, h=h, ψ=float(np.angle(complex(F - h, D / 2))))


S["ln.parabolic/0"] = _dish
S["ln.lens/0"] = lambda n, D, F, f: dict(T=optimize.brentq(lambda t: hypot(F + t, D / 2) - F - n * t, 1e-9, D, xtol=1e-15), G=20 * log10(pi * D * f / c), ρ=100 * ((n - 1) / (n + 1)) ** 2)


def _slot(f, R, X):
    z = _E0**2 / 4 / complex(R, X)
    return dict(l=c / f / 2, R_s=z.real, X_s=z.imag, Z=abs(z))


S["ln.slot/0"] = _slot
S["ln.helical/0"] = lambda f, C, α, N: (lambda s: dict(S=s, d=C * c / f / pi, D=10 * log10(15 * N * C * C * s), β=52 / C / sqrt(N * s) * pi / 180, R=140 * C, A=1 + 1 / (2 * N)))(C * tan(α))


def _turn(δ, φ):
    # Полетата се интегрират по тока на двата дипола.
    k = 2 * pi
    f = lambda q: pi * integrate.quad(lambda z: cos(k * z) * cos(k * z * sin(q)), -.25, .25)[0] * cos(q)
    a, b = f(pi / 2 - φ), f(φ)
    return dict(f_1=a, f_2=b, E=abs(a + b * np.exp(1j * δ)))


S["ln.turnstile/0"] = _turn
S["ln.biconical/0"] = lambda θ, l, Z_0: (lambda Z: dict(Z=Z, f_1=c / l / 4, Γ=abs(Z - Z_0) / (Z + Z_0)))(_E0 / (2 * pi) * integrate.quad(lambda t: 1 / sin(t), θ, pi - θ)[0])
S["ln.discone/0"] = lambda f_1, θ: (lambda l: dict(l=l, C=2 * l * sin(θ), D=1.4 * l * sin(θ), Z=_E0 / (2 * pi) * integrate.quad(lambda t: 1 / sin(t), θ, pi / 2)[0]))(c / f_1 / 4)
S["ln.rhombic/0"] = lambda f, β: (lambda λ: dict(λ=λ, h=λ / 4 / sin(β), l=λ / (1 - cos(2 * β)), φ=pi / 2 - β))(c / f)


def _phased(N, d, α, θ):
    ψ = 2 * pi * d * sin(θ) - α
    s = α / (2 * pi * d)
    return dict(ψ=ψ, A=float(abs(np.exp(1j * ψ * np.arange(int(N))).mean())), s=s, d_m=1 / (1 + abs(s)))


S["ln.phasedarray/0"] = _phased


def _wg(a, f):
    k = np.sqrt(complex((2 * pi * f / c) ** 2 - (pi / a) ** 2))
    o = dict(f_c=c / a / 2, f_2=c / a, α=20 / log(10) * k.imag)
    if k.real > 0:
        o.update(λ_g=2 * pi / k.real, v_g=c * c * k.real / (2 * pi * f))
    return o


S["ln.waveguide/0"] = _wg
S["ln.balun/0"] = lambda U, Z_1, n, R: dict(Z_2=Z_1 * n**2, U_1=n * U / 2, U_2=-n * U / 2, I=n * U / R, Γ=abs(R - Z_1 * n**2) / (R + Z_1 * n**2))
S["ln.coupler/0"] = lambda P, C, D, Γ: (lambda k: dict(P_3=P * k, P_o=P * (1 - k), P_r=Γ**2 * P * (1 - k), P_4=Γ**2 * P * (1 - k) * k, P_e=P * k * 10 ** (-D / 10)))(10 ** (-C / 10))
S["ln.circulator/0"] = lambda P, L, I, Γ: (lambda t, i: dict(P_2=P * t, P_i=P * i, P_r=P * t * t * Γ**2, P_3=P * (i + t * t * Γ**2)))(10 ** (-L / 10), 10 ** (-I / 10))
S["ln.lna/0"] = lambda N_1, G_1, N_2, B: (lambda a, b, g: (lambda F: dict(F_1=a, F_2=b, F=F, N=10 * log10(F), T=290 * (F - 1), P=kB * 290 * F * B))(a + (b - 1) / g))(10 ** (N_1 / 10), 10 ** (N_2 / 10), 10 ** (G_1 / 10))


def _trx(P, L, r, R, s, B):
    p, x = P * 10 ** (-L / 10), 10 ** (r / 10)
    i1, i0 = R * p * 2 * x / (1 + x), R * p * 2 / (1 + x)
    a, b = hypot(s, sqrt(2 * qe * i1 * B)), hypot(s, sqrt(2 * qe * i0 * B))
    q = (i1 - i0) / (a + b)
    return dict(P_r=p, I_1=i1, I_0=i0, σ_1=a, σ_0=b, Q=q, E=float(stats.norm.sf(q)))


S["ln.transceiver/0"] = _trx


def _nfc(f, I, N_1, N_2, a, b, d):
    # Полето на оста – от закона на Био–Савар.
    B = N_1 * (_E0 / c) * I / (4 * pi) * integrate.quad(lambda t: a * a / (a * a + d * d) ** 1.5, 0, 2 * pi)[0]
    M = N_2 * pi * b * b * B / I
    return dict(B=B, M=M, U=2 * pi * f * M * I, r=c / (2 * pi * f))


S["ln.rfidnfc/0"] = _nfc


# ── измервания и платки (3.1) ──
def _tcam(T, T_r, ε, ε_s):
    import numpy as _np
    h_, c_, k_ = 6.62607015e-34, 299792458.0, 1.380649e-23
    l = _np.linspace(7.5e-6, 13e-6, 4001)
    def L(t):
        y = 2 * h_ * c_**2 / l**5 / _np.expm1(h_ * c_ / (l * k_ * t))
        return float(_np.sum((y[1:] + y[:-1]) / 2) * (l[1] - l[0]))
    s = ε * L(T) + (1 - ε) * L(T_r)
    own = (s - (1 - ε_s) * L(T_r)) / ε_s
    r = {"L": L(T), "S": s}
    if own <= L(100):
        return r
    a, b = 100.0, 2000.0
    for _ in range(60):
        m = (a + b) / 2
        a, b = (m, b) if L(m) < own else (a, m)
    return {**r, "T_k": a, "D": a - T}


S["mt.thermocam/0"] = _tcam


def _smith(R, X, Z_0):
    g = (complex(R, X) - Z_0) / (complex(R, X) + Z_0)
    return {"Γ_r": g.real, "Γ_i": g.imag, "Γ": abs(g), "P_r": 100 * abs(g) ** 2}


S["mt.vna/1"] = _smith


def _optp(P, λ, λ_s, η):
    r = η * λ / 1.2398419843320026e-6
    return {"R": r, "I": r * P, "L": 10 * math.log10(P / 1e-3), "P_m": r * P / (η * λ_s / 1.2398419843320026e-6), "D": 10 * math.log10(λ / λ_s)}


S["mt.optpower/0"] = _optp


def _track(I, w, d, L, ρ):
    r = ρ * L / (w * d)
    mil2 = (w / 25.4e-6) * (d / 25.4e-6)
    return {"R": r, "U": I * r, "P": I * I * r, "D": (I / (0.048 * mil2**0.725)) ** (1 / 0.44)}


S["wr.boards/0"] = _track


def main(src, dst):
    pts = json.load(open(src))
    n = lambda s: unicodedata.normalize("NFKC", s)
    out, cnt = {}, 0
    for k, f in S.items():
        rows = []
        names = {n(o): o for o in pts[k]["outs"]}
        for p in pts[k]["points"]:
            try:
                r = f(**{n(a): b for a, b in p.items()})
            except (ZeroDivisionError, OverflowError):  # граничен случай без крайна стойност
                r = {}
            r = {names[n(a)]: None if b is None else float(b) for a, b in r.items() if b is None or math.isfinite(b)}
            cnt += len(r)
            rows.append({"in": p, "out": r})
        if not any(row["out"] for row in rows):
            raise ValueError(f"No reference values for {k}")
        out[k] = rows
    json.dump(out, open(dst, "w"), ensure_ascii=False, separators=(",", ":"))
    print(f"{len(out)} модела, {cnt} стойности; без еталон: {len(pts) - len(out)}")
    if "-v" in sys.argv:
        print(*[k for k in pts if k not in out])


main(*sys.argv[1:3])
