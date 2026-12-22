import * as React from 'react';
import { cva, type VariantProps } from 'class-variance-authority';
import { cn } from '@/lib/utils';

const badgeVariants = cva(
  'inline-flex h-5 shrink-0 items-center gap-1.5 whitespace-nowrap rounded-full border px-2 text-[11px] font-medium leading-none [&_svg]:size-3',
  {
    variants: {
      variant: {
        neutral: 'border-line bg-raised text-ink-muted',
        hermes: 'border-hermes/30 bg-hermes/10 text-hermes-soft',
        ok: 'border-ok/25 bg-ok/10 text-ok',
        warn: 'border-warn/25 bg-warn/10 text-warn',
        bad: 'border-bad/30 bg-bad/12 text-[#fda4af]',
        outline: 'border-line bg-transparent text-ink-muted',
      },
    },
    defaultVariants: {
      variant: 'neutral',
    },
  },
);

export interface BadgeProps extends React.ComponentProps<'span'>, VariantProps<typeof badgeVariants> {}

export function Badge({ className, variant, ...props }: BadgeProps) {
  return <span className={cn(badgeVariants({ variant }), className)} {...props} />;
}
