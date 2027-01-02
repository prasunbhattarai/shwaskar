import { iconPaths, type IconName } from './iconPaths'

export const Icon = ({ name }: { name: IconName }) => (
  <svg className="icon" viewBox="0 -960 960 960" aria-hidden="true">
    <path d={iconPaths[name]} />
  </svg>
)
