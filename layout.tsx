import type { Metadata } from 'next';
import './globals.css';
export const metadata: Metadata = { title:'ATLAS — Elite Coaching', description:'Plataforma premium de gestão e prescrição de treinamento físico.' };
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="pt-BR"><body>{children}</body></html>; }
