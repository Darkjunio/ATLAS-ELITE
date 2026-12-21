export type Role = 'admin' | 'personal' | 'student';
export type Exercise = { id:string; name:string; muscle_group:string; equipment:string; level:string; movement:string; description:string; instructions:string; is_global:boolean };
export type Student = { id:string; full_name:string; email:string|null; goal:string|null; status:string; created_at:string };
export type Workout = { id:string; name:string; student_id:string; status:string; created_at:string };
