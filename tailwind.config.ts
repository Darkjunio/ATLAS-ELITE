import type { Config } from 'tailwindcss';
const config: Config = { content: ['./app/**/*.{ts,tsx}', './components/**/*.{ts,tsx}'], theme: { extend: { colors: { atlas: { bg:'#0c0e0f',panel:'#141718',line:'#252a2b',gold:'#c9a96e',muted:'#92999a' } }, boxShadow:{soft:'0 18px 60px rgba(0,0,0,.25)'} } }, plugins: [] };
export default config;
