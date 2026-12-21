import type { Metadata } from 'next';
import './globals.css';
export const metadata: Metadata = {
  title: { default: 'ATLAS ELITE — Gestão de Treinamento', template: '%s | ATLAS ELITE' },
  description: 'Gestão, prescrição e acompanhamento de treinamento físico para profissionais e alunos.',
  applicationName: 'ATLAS ELITE',
  icons: { icon: '/icon.svg' },
  robots: { index: false, follow: false },
};
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="pt-BR"><body>{children}</body></html>; }
