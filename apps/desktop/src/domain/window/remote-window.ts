/**
 * Contexto delimitado: Window.
 * Catálogo e estado das janelas remotas do Mac, com mapeamento de coordenadas
 * entre o cliente e a janela (incluindo a razão de pixels Retina).
 */

export type WindowId = string;

/** Tipo de app usado apenas para escolher o glifo e a pré-visualização da janela. */
export type AppKind = 'browser' | 'terminal' | 'editor' | 'slides' | 'finder' | 'generic';

export type WindowState = 'normal' | 'focused' | 'minimized';

export type WindowControlAction = 'focus' | 'minimize' | 'restore' | 'close';

/**
 * Geometria da janela no Mac, em points (unidades lógicas do macOS) — a mesma
 * unidade de `CGWindowBounds`. Pixels físicos = points × scaleFactor.
 */
export interface WindowBounds {
  x: number;
  y: number;
  width: number;
  height: number;
  scaleFactor: number;
}

export interface RemoteWindow {
  id: WindowId;
  appName: string;
  appKind: AppKind;
  title: string;
  bounds: WindowBounds;
  state: WindowState;
  /** Camada da janela no WindowServer (janela principal = 0; popups > 0). */
  layer: number;
}

export interface Point {
  x: number;
  y: number;
}

export interface Size {
  width: number;
  height: number;
}

/** Resolução física capturada pelo servidor (pixels pares, exigência de codecs 4:2:0). */
export function capturePixelSize(bounds: WindowBounds): Size {
  const even = (value: number) => {
    const rounded = Math.max(2, Math.round(value));
    return rounded - (rounded % 2);
  };
  return {
    width: even(bounds.width * bounds.scaleFactor),
    height: even(bounds.height * bounds.scaleFactor),
  };
}

function clamp(value: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, value));
}

/**
 * Converte coordenadas entre a superfície do cliente (px lógicos exibidos) e a
 * janela remota (points do macOS).
 *
 * O cliente pode exibir a janela em tamanho diferente do original (redimensionou
 * ou está em outro DPI). A conversão passa pela fração relativa da janela, então
 * funciona para qualquer escala; o fator Retina só entra na resolução de captura
 * (`capturePixelSize`), nunca na posição do evento.
 */
export class CoordinateMapper {
  constructor(private readonly bounds: WindowBounds) {}

  /** Points → pixels físicos (stream). */
  get pixelSize(): Size {
    return capturePixelSize(this.bounds);
  }

  /** Ponto do cliente (px lógicos) → ponto da janela remota (points do macOS). */
  clientToRemote(point: Point, clientSize: Size): Point {
    const fx = clamp(point.x, 0, clientSize.width) / Math.max(1, clientSize.width);
    const fy = clamp(point.y, 0, clientSize.height) / Math.max(1, clientSize.height);
    return {
      x: Math.round(fx * this.bounds.width),
      y: Math.round(fy * this.bounds.height),
    };
  }

  /** Ponto da janela remota (points) → ponto no cliente (px lógicos). */
  remoteToClient(point: Point, clientSize: Size): Point {
    const fx = clamp(point.x, 0, this.bounds.width) / Math.max(1, this.bounds.width);
    const fy = clamp(point.y, 0, this.bounds.height) / Math.max(1, this.bounds.height);
    return {
      x: Math.round(fx * clientSize.width),
      y: Math.round(fy * clientSize.height),
    };
  }
}

/** Estado da janela depois de um pedido de controle vindo do cliente. */
export function nextWindowState(state: WindowState, action: WindowControlAction): WindowState | null {
  switch (action) {
    case 'focus':
      return 'focused';
    case 'minimize':
      return 'minimized';
    case 'restore':
      return state === 'minimized' ? 'normal' : state;
    case 'close':
      return null;
  }
}

/**
 * Aplica foco a uma janela: ela vira `focused` (restaurando se estava minimizada)
 * e as demais janelas focadas voltam a `normal`.
 */
export function focusWindowInList(windows: RemoteWindow[], windowId: WindowId): RemoteWindow[] {
  return windows.map((window) => {
    if (window.id === windowId) {
      return { ...window, state: 'focused' };
    }
    return window.state === 'focused' ? { ...window, state: 'normal' } : window;
  });
}
