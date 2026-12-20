--!strict
-- Effects/Params : paramètres effectifs d'un effet selon les réglages du joueur (module pur, configuration injectée).
-- Réduction des flashs (ENF-ACC-002), secousse de caméra plafonnée et désactivable (ENF-VIS-005), qualité (variante allégée).

export type Settings = { flashReduction: boolean?, cameraShake: string?, vfxQuality: string? }

local Params = {}

function Params.level(cfg: any, vfxQuality: string?): (string, any)
	local quality = cfg.Quality
	local name = vfxQuality or quality.Default
	name = quality.Alias[name] or name
	if quality.Levels[name] == nil then
		name = quality.Default
	end
	return name, quality.Levels[name]
end

-- Secousse demandée par un effet : { duration, amplitude } ou nil (désactivée, absente ou négligeable).
function Params.shake(cfg: any, def: any, settings: Settings): { duration: number, amplitude: number }?
	local key = def.Shake
	if key == nil or settings.cameraShake == cfg.Accessibility.ShakeOffValue then
		return nil
	end
	local level = cfg.Camera.Levels[key]
	if level == nil then
		return nil
	end
	local cap = if level.Ultimate then cfg.Camera.UltimateMaxDuration else cfg.Camera.MaxDuration
	local _, quality = Params.level(cfg, settings.vfxQuality)
	local amplitude = level.Amplitude * quality.Intensity
	if amplitude < cfg.Build.ShakeMinAmplitude then
		return nil
	end
	return { duration = math.min(level.Duration, cap), amplitude = amplitude }
end

-- options : { duration: number? } (durée serveur), settings : réglages locaux.
-- Retourne nil si l'effet est ignoré (décoratif en qualité Low).
export type Resolved = {
	id: string,
	owner: string,
	prio: number,
	family: string,
	shape: string,
	radius: number,
	height: number?,
	angle: number?,
	duration: number,
	transparency: number,
	grow: string,
	color: { number },
	particles: number,
	cost: number,
	flash: boolean,
	follow: boolean,
	telegraph: boolean,
	slats: number,
	shake: { duration: number, amplitude: number }?,
	quality: string,
}

function Params.resolve(cfg: any, id: string, def: any, options: any, settings: Settings): Resolved?
	local qualityName, quality = Params.level(cfg, settings.vfxQuality)
	if def.Decorative and not quality.Decorative then
		return nil
	end
	local flashReduced = def.Flash == true and settings.flashReduction == true
	local duration = (options and options.duration) or def.Duration
	if flashReduced then
		duration = math.min(duration, cfg.Accessibility.FlashReducedLifetime)
	end

	local transparency = math.max(def.Transparency or cfg.Safety.MinTransparency, cfg.Safety.MinTransparency)
	-- Intensité plus faible = effet plus transparent ; le plancher de Safety reste respecté.
	transparency = transparency + (1 - transparency) * (1 - quality.Intensity)
	if flashReduced then
		transparency = transparency + (1 - transparency) * (1 - cfg.Accessibility.FlashReducedOpacity)
	end

	local particles = math.floor((def.Count or 0) * quality.ParticleScale)
	if flashReduced then
		particles = math.floor(particles * cfg.Accessibility.FlashReducedParticleScale)
	end

	local color = cfg.Palette.Owner[def.Owner] or cfg.Palette.Owner.Common
	if def.Tint and cfg.Palette.Tint[def.Tint] then
		color = cfg.Palette.Tint[def.Tint]
	end

	return {
		id = id,
		owner = def.Owner,
		prio = def.Prio,
		family = def.Family,
		shape = def.Shape or "Ball",
		radius = def.Radius,
		height = def.Height,
		angle = def.Angle,
		duration = duration,
		transparency = math.min(transparency, 1),
		grow = def.Grow or "Static",
		color = color,
		particles = particles,
		cost = particles,
		flash = def.Flash == true,
		follow = def.Follow == true,
		telegraph = def.Telegraph == true,
		slats = math.max(1, math.floor(cfg.Build.ConeSlats * quality.SlatScale)),
		shake = Params.shake(cfg, def, settings),
		quality = qualityName,
	}
end

return Params
