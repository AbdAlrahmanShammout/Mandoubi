import { useEffect, useId, useRef, useState, type ReactElement } from 'react';
import { Icon } from '@/components/icon';

interface StatusChoice {
  readonly value: string;
  readonly label: string;
  readonly tone: string;
}

interface StatusMenuProps {
  readonly value: string;
  readonly options: readonly StatusChoice[];
  readonly onSelect: (value: string) => void;
}

/**
 * Status chip that opens the other allowed statuses in the same badge shape.
 */
export function StatusMenu({ value, options, onSelect }: StatusMenuProps): ReactElement {
  const [isOpen, setIsOpen] = useState(false);
  const menuId = useId();
  const rootRef = useRef<HTMLSpanElement>(null);
  const current = options.find((option) => option.value === value) ?? options[0];
  useEffect(() => {
    if (!isOpen) {
      return undefined;
    }
    const closeOnOutside = (event: MouseEvent): void => {
      const target = event.target;
      if (target instanceof Node && !rootRef.current?.contains(target)) {
        setIsOpen(false);
      }
    };
    const closeOnEscape = (event: KeyboardEvent): void => {
      if (event.key === 'Escape') {
        setIsOpen(false);
      }
    };
    document.addEventListener('mousedown', closeOnOutside);
    document.addEventListener('keydown', closeOnEscape);
    return () => {
      document.removeEventListener('mousedown', closeOnOutside);
      document.removeEventListener('keydown', closeOnEscape);
    };
  }, [isOpen]);
  if (!current || options.length < 2) {
    return <span className={`badge badge-${current?.tone ?? 'neutral'}`}>{current?.label ?? value}</span>;
  }
  const choose = (next: string): void => {
    setIsOpen(false);
    if (next !== value) {
      onSelect(next);
    }
  };
  return (
    <span className="status-menu" ref={rootRef}>
      <button type="button" className={`badge badge-${current.tone} status-menu-trigger`} aria-haspopup="listbox" aria-expanded={isOpen} aria-controls={menuId} onClick={() => setIsOpen((open) => !open)}>
        {current.label}
        <Icon name="chevron" size={12} />
      </button>
      {isOpen && (
        <span className="status-menu-list" id={menuId} role="listbox">
          {options.map((option) => (
            <button key={option.value} type="button" className={`badge badge-${option.tone}${option.value === value ? ' is-current' : ''}`} role="option" aria-selected={option.value === value} onClick={() => choose(option.value)}>
              {option.label}
            </button>
          ))}
        </span>
      )}
    </span>
  );
}
