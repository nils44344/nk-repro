// @vitest-environment jsdom
import { expect, test } from 'vitest'

test('createObjectURL accepts a jsdom Blob', () => {
  expect(URL.createObjectURL(new Blob(['hi']))).toMatch(/^blob:/)
})

test('createObjectURL accepts a jsdom File', () => {
  expect(URL.createObjectURL(new File(['hi'], 'a.txt'))).toMatch(/^blob:/)
})
