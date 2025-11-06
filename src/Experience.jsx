import { shaderMaterial, Sparkles, Center, useTexture, useGLTF, OrbitControls, useFBO } from '@react-three/drei' // Import useFBO
import portalVertexShader from './shaders/portal/vertex.glsl'
import portalFragmentShader from './shaders/portal/fragment.glsl'
import enterVertexShader from './shaders/enter/vertex.glsl'
import enterFragmentShader from './shaders/enter/fragment.glsl'
import * as THREE from 'three'
import { useFrame, extend } from '@react-three/fiber'
import { useRef } from 'react'

const PortalMaterial = shaderMaterial(
    {
        uTime: 0
    },
    portalVertexShader,
    portalFragmentShader
)

const EnterMaterial = shaderMaterial(
    {
        uTime: 0,
        // 1. Add new uniforms for the screen texture and resolution
        u_screenTexture: null,
        u_resolution: new THREE.Vector2() 
    },
    enterVertexShader,
    enterFragmentShader
)

extend({ PortalMaterial })
extend({ EnterMaterial })

export default function Experience() {
    const { nodes } = useGLTF('./model/Portal_base.glb')
    const enter = useGLTF('./model/enter.glb')

    const bakedTexture = useTexture('./model/Baked_Base.jpg')
    bakedTexture.flipY = false

    const portalMaterial = useRef()
    const enterMaterial = useRef()
    const enterMesh = useRef() // 2. Create a ref for the enter mesh
    const fbo = useFBO() // 3. Create the Frame Buffer Object (render target)

    // 4. Combine your useFrame calls into one
    useFrame((state, delta) => {
        const { gl, scene, camera } = state

        // Update time for both materials
        portalMaterial.current.uTime += delta
        enterMaterial.current.uTime += delta

        // --- This is the new render-to-texture logic ---

        // 5. Hide the portal mesh
        enterMesh.current.visible = false

        // 6. Render the scene (without portal) to the FBO
        gl.setRenderTarget(fbo)
        gl.clear()
        gl.render(scene, camera)

        // 7. Render the full scene (with portal) to the screen
        enterMesh.current.visible = true
        gl.setRenderTarget(null)

        // 8. Pass the FBO texture and resolution to the enter shader
        enterMaterial.current.uniforms.u_screenTexture.value = fbo.texture
        enterMaterial.current.uniforms.u_resolution.value.set(fbo.width, fbo.height)
    })

    return <>
        <color args={['#0f151a']} attach="background" />

        <OrbitControls makeDefault />
        <Center>
            <mesh geometry={nodes.Export.geometry}>
                <meshBasicMaterial map={bakedTexture} />
            </mesh>

            <mesh
                geometry={nodes.Circle.geometry}
                position={nodes.Circle.position}
                rotation={nodes.Circle.rotation}
            >
                <portalMaterial ref={portalMaterial} />
            </mesh>

            {/* 9. Add the ref and transparent prop to the enter mesh */}
            <mesh ref={enterMesh} geometry={enter.nodes.Plane.geometry}>
                <enterMaterial 
                    ref={enterMaterial} 
                    transparent={true} 
                    depthWrite={false}
                /> 
            </mesh>

            <Sparkles
                size={6}
                scale={[4, 2, 4]}
                position={[0, 1.5, 0]}
                speed={0.2}
                count={40}
                color={'#C0EBFF'}
            />
        </Center>
    </>
}