import * as React from 'react';
import * as SwitchPrimitive from '@radix-ui/react-switch';
import { cn } from '@/lib/utils';

export function Switch({ className, ...props }: React.ComponentProps<typeof SwitchPrimitive.Root>) {
  return (
    <SwitchPrimitive.Root
      className={cn(
        'peer inline-flex h-6 w-10 shrink-0 cursor-pointer items-center rounded-full border border-line bg-inset p-0.5 transition-colors duration-150 data-[state=checked]:border-hermes/60 data-[state=checked]:bg-hermes disabled:cursor-not-allowed disabled:opacity-45',
        className,
      )}
      {...props}
    >
      <SwitchPrimitive.Thumb className="pointer-events-none block size-[18px] rounded-full bg-ink-muted shadow-sm transition-transform duration-150 ease-out data-[state=checked]:translate-x-4 data-[state=checked]:bg-[#22060c] data-[state=unchecked]:translate-x-0" />
    </SwitchPrimitive.Root>
  );
}
