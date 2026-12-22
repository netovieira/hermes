import * as React from 'react';
import { Slot } from '@radix-ui/react-slot';
import { cva, type VariantProps } from 'class-variance-authority';
import { cn } from '@/lib/utils';

// Botão base do Hermes. O primário usa texto escuro sobre o carmim para atingir
// contraste AA (texto claro sobre #f43f5e ficaria abaixo de 4,5:1).
const buttonVariants = cva(
  'inline-flex shrink-0 cursor-pointer items-center justify-center gap-2 whitespace-nowrap rounded-lg text-sm font-semibold transition-[background-color,border-color,color,box-shadow,translate] duration-150 ease-out active:translate-y-px disabled:pointer-events-none disabled:opacity-45 [&_svg]:shrink-0 [&_svg:not([class*=size-])]:size-4',
  {
    variants: {
      variant: {
        primary:
          'bg-hermes text-[#22060c] shadow-[inset_0_1px_0_rgba(255,255,255,0.25)] hover:bg-[#fb6279]',
        secondary:
          'border border-line bg-raised text-ink hover:border-line-strong hover:bg-[#111a2c]',
        outline:
          'border border-line bg-transparent text-ink-soft hover:border-line-strong hover:bg-raised hover:text-ink',
        ghost: 'text-ink-muted hover:bg-raised hover:text-ink',
        danger:
          'border border-bad/30 bg-bad/10 text-[#fecdd3] hover:border-bad/50 hover:bg-bad/20',
      },
      size: {
        sm: 'h-8 px-3 text-[13px]',
        md: 'h-9 px-4',
        lg: 'h-10 px-5',
        icon: 'size-8',
        'icon-sm': 'size-7 [&_svg:not([class*=size-])]:size-3.5',
      },
    },
    defaultVariants: {
      variant: 'primary',
      size: 'md',
    },
  },
);

export interface ButtonProps
  extends React.ComponentProps<'button'>,
    VariantProps<typeof buttonVariants> {
  asChild?: boolean;
}

export function Button({ className, variant, size, asChild = false, ...props }: ButtonProps) {
  const Component = asChild ? Slot : 'button';
  return <Component className={cn(buttonVariants({ variant, size }), className)} {...props} />;
}

export { buttonVariants };
